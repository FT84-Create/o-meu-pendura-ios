import { after, before, beforeEach, test } from "node:test";
import { readFile } from "node:fs/promises";
import assert from "node:assert/strict";
import {
  initializeTestEnvironment, assertFails, assertSucceeds,
} from "@firebase/rules-unit-testing";
import {
  doc, collection, getDocFromServer, getDocs, setDoc, deleteDoc,
  writeBatch, increment, serverTimestamp, Timestamp, query, where, setLogLevel, deleteField,
} from "firebase/firestore";

setLogLevel("silent");
let env;
const projectId = "demo-pendura-beta";
const id1 = "0123456789abcdef0123456789abcdef";
const id2 = "fedcba9876543210fedcba9876543210";
const conta = (uid = "ana", provider = "password") =>
  env.authenticatedContext(uid, { firebase: { sign_in_provider: provider } }).firestore();

before(async () => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST, "Executa com firebase emulators:exec; nunca em produção.");
  env = await initializeTestEnvironment({
    projectId,
    firestore: { rules: await readFile(new URL("../../firestore.apoio.rules", import.meta.url), "utf8") },
  });
});
after(async () => { await env?.cleanup(); });
beforeEach(async () => {
  await env.clearFirestore();
  await configurar(true, Date.now() + 86400000);
});
async function configurar(ativa, fim) {
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), "beta_config/publica"), {
      ativa, fimExclusivo: Timestamp.fromMillis(fim),
    });
  });
}
function registar(db, id, extra = {}) {
  const lote = writeBatch(db);
  lote.set(doc(db, "beta_instalacoes", id), {
    versao: "0.2.1", compilacao: "3", plataforma: "Android",
    criadaEm: serverTimestamp(), utilizadorId: "ana",
    edicao: "BETATESTER_V1", ...extra,
  });
  lote.set(doc(db, "beta_estatisticas/tester_v1"), {
    total: increment(1), ultimaInstalacao: id, atualizadoEm: serverTimestamp(),
  }, { merge: true });
  return lote.commit();
}
test("Conta pode ler configuração e acesso próprio ausente, sem criar documento", async () => {
  const db = conta();
  await assertSucceeds(getDocFromServer(doc(db, "beta_config/publica")));
  const r = await assertSucceeds(getDocFromServer(doc(db, "beta_acesso/ana")));
  assert.equal(r.exists(), false);
  await assertFails(getDocs(collection(db, "beta_acesso")));
  await assertFails(getDocFromServer(doc(db, "beta_acesso/bruno")));
  await assertFails(setDoc(doc(db, "beta_acesso/ana"), { permitido: true }));
});
test("Convidado e sessão anónima não recebem acesso nem configuração", async () => {
  for (const db of [env.unauthenticatedContext().firestore(), conta("anon", "anonymous")]) {
    await assertFails(getDocFromServer(doc(db, "beta_config/publica")));
    await assertFails(getDocFromServer(doc(db, "beta_acesso/anon")));
    await assertFails(registar(db, id1));
  }
});
test("Cliente não altera prazo, suspensão ou estatísticas arbitrárias", async () => {
  const db = conta();
  await assertFails(setDoc(doc(db, "beta_config/publica"), {
    ativa: true, fimExclusivo: Timestamp.fromMillis(Date.now() + 99999999),
  }));
  await assertFails(setDoc(doc(db, "beta_estatisticas/tester_v1"), {
    total: 999, ultimaInstalacao: id1, atualizadoEm: serverTimestamp(),
  }));
});
test("Prazo vencido recusa acesso mas permite conhecer a configuração", async () => {
  await configurar(true, Date.now() - 1000);
  const db = conta();
  await assertSucceeds(getDocFromServer(doc(db, "beta_config/publica")));
  await assertFails(getDocFromServer(doc(db, "beta_acesso/ana")));
  await assertFails(registar(db, id1));
});
test("Suspensão e configuração ausente recusam acesso", async () => {
  const db = conta();
  await configurar(false, Date.now() + 86400000);
  await assertFails(getDocFromServer(doc(db, "beta_acesso/ana")));
  await env.withSecurityRulesDisabled((c) => deleteDoc(doc(c.firestore(), "beta_config/publica")));
  await assertFails(getDocFromServer(doc(db, "beta_acesso/ana")));
});
test("Registo e contador confirmam atomicamente duas ativações", async () => {
  const db = conta();
  await assertSucceeds(registar(db, id1));
  await assertSucceeds(registar(db, id2));
  await env.withSecurityRulesDisabled(async (c) => {
    const r = await getDocFromServer(doc(c.firestore(), "beta_estatisticas/tester_v1"));
    assert.equal(r.data().total, 2);
    assert.equal(r.data().ultimaInstalacao, id2);
    const instalacao = (await getDocFromServer(doc(c.firestore(), "beta_instalacoes", id1))).data();
    assert.deepEqual(Object.keys(instalacao).sort(), ["compilacao", "criadaEm", "edicao", "plataforma", "utilizadorId", "versao"]);
  });
});
test("Repetir a instalação falha sem duplicar contador", async () => {
  const db = conta();
  await assertSucceeds(registar(db, id1));
  await assertFails(registar(db, id1));
  await env.withSecurityRulesDisabled(async (c) => {
    assert.equal((await getDocFromServer(doc(c.firestore(), "beta_estatisticas/tester_v1"))).data().total, 1);
  });
});
test("Registo isolado, incremento isolado e dados pessoais adicionais são recusados", async () => {
  const db = conta();
  await assertFails(setDoc(doc(db, "beta_instalacoes", id1), {
    versao: "0.2.1", compilacao: "3", plataforma: "Android", criadaEm: serverTimestamp(),
  }));
  await assertFails(registar(db, id1, { email: "privado@example.com" }));
  await assertFails(setDoc(doc(db, "beta_estatisticas/tester_v1"), {
    total: increment(1), ultimaInstalacao: id1, atualizadoEm: serverTimestamp(),
  }, { merge: true }));
});
function apagarAtivacao(db, id) {
  const lote = writeBatch(db);
  lote.delete(doc(db, "beta_instalacoes", id));
  lote.update(doc(db, "beta_estatisticas/tester_v1"), {ultimaInstalacao: deleteField()});
  return lote.commit();
}
test("Identificador só é limpo ao apagar a ativação do próprio titular", async () => {
  const db = conta();
  await assertSucceeds(registar(db, id1));
  const lote = writeBatch(db);
  lote.update(doc(db, "beta_estatisticas/tester_v1"), {ultimaInstalacao: deleteField()});
  await assertFails(lote.commit());
  await assertSucceeds(apagarAtivacao(db, id1));
  await env.withSecurityRulesDisabled(async (c) => {
    const r = (await getDocFromServer(doc(c.firestore(), "beta_estatisticas/tester_v1"))).data();
    assert.equal(r.total, 1);
    assert.equal(Object.hasOwn(r, "ultimaInstalacao"), false);
  });
});
test("Limpeza não altera o último identificador de outra conta", async () => {
  const db = conta();
  await assertSucceeds(registar(db, id1));
  await assertSucceeds(registar(conta("bruno"), id2, {utilizadorId: "bruno"}));
  await assertFails(apagarAtivacao(db, id1));
  await assertSucceeds(deleteDoc(doc(db, "beta_instalacoes", id1)));
  await env.withSecurityRulesDisabled(async (c) => {
    const r = (await getDocFromServer(doc(c.firestore(), "beta_estatisticas/tester_v1"))).data();
    assert.equal(r.total, 2);
    assert.equal(r.ultimaInstalacao, id2);
  });
});
test("Cliente só consulta e apaga registos de ativação da sua conta", async () => {
  const db = conta(), outra = conta("bruno");
  await assertSucceeds(registar(db, id1));
  await assertSucceeds(getDocFromServer(doc(db, "beta_instalacoes", id1)));
  await assertFails(getDocFromServer(doc(outra, "beta_instalacoes", id1)));
  await assertFails(deleteDoc(doc(outra, "beta_instalacoes", id1)));
  await assertFails(getDocFromServer(doc(db, "beta_estatisticas/tester_v1")));
  await assertFails(getDocs(collection(db, "beta_instalacoes")));
  await assertFails(deleteDoc(doc(db, "beta_instalacoes", id1)));
  await assertSucceeds(apagarAtivacao(db, id1));
});

function enviar(db, id, { total = 1, inicio = serverTimestamp(), uid = "ana" } = {}) {
  const lote = writeBatch(db);
  lote.set(doc(db, "apoio_mensagens", id), {
    categoria: "sugestao", mensagem: "Mensagem de teste público.", email: "",
    versao: "1.0.0-beta.1", compilacao: "3", plataforma: "Android",
    criadoEm: serverTimestamp(), utilizadorId: uid, edicao: "BETATESTER_V1",
  });
  lote.set(doc(db, "apoio_limites", uid), {
    total, inicioPeriodo: inicio, ultimoEnvio: serverTimestamp(),
    ultimaMensagem: id, edicao: "BETATESTER_V1",
  });
  return lote.commit();
}
async function quota(total, inicioMs, ultimoMs) {
  await env.withSecurityRulesDisabled(async (c) => setDoc(doc(c.firestore(), "apoio_limites/ana"), {
    total, inicioPeriodo: Timestamp.fromMillis(inicioMs), ultimoEnvio: Timestamp.fromMillis(ultimoMs),
    ultimaMensagem: "12345678901234567890", edicao: "BETATESTER_V1",
  }));
}
test("Apoio requer conta e grava mensagem e limite atomicamente", async () => {
  const db = conta();
  await assertFails(enviar(env.unauthenticatedContext().firestore(), "12345678901234567890"));
  await assertFails(enviar(conta("anon", "anonymous"), "12345678901234567890"));
  await assertSucceeds(enviar(db, "12345678901234567890"));
  await assertSucceeds(getDocFromServer(doc(db, "apoio_mensagens/12345678901234567890")));
  await assertFails(getDocFromServer(doc(conta("bruno"), "apoio_mensagens/12345678901234567890")));
  await assertFails(getDocFromServer(doc(conta("bruno"), "apoio_limites/ana")));
});
test("Intervalo mínimo é imposto no servidor mesmo com outro ID", async () => {
  const db = conta();
  await assertSucceeds(enviar(db, "12345678901234567890"));
  await assertFails(enviar(db, "12345678901234567891", {
    total: 2, inicio: Timestamp.fromMillis(Date.now() - 1000),
  }));
  await assertFails(deleteDoc(doc(db, "apoio_limites/ana")));
});
test("Segundo envio mantém o período e incrementa a contagem", async () => {
  const agora = Date.now(), inicio = agora - 180000;
  await quota(1, inicio, agora - 61000);
  await assertSucceeds(enviar(conta(), "12345678901234567891", {
    total: 2, inicio: Timestamp.fromMillis(inicio),
  }));
});
test("Cinco mensagens por hora bloqueiam a sexta; novo período pode reiniciar", async () => {
  const agora = Date.now(), inicio = agora - 1800000;
  await quota(5, inicio, agora - 120000);
  await assertFails(enviar(conta(), "12345678901234567891", {
    total: 6, inicio: Timestamp.fromMillis(inicio),
  }));
  await assertFails(enviar(conta(), "12345678901234567892", { total: 1 }));
  await quota(5, agora - 7200000, agora - 120000);
  await assertSucceeds(enviar(conta(), "12345678901234567893"));
});
test("Não aceita mensagem isolada, quota isolada ou UID de outra conta", async () => {
  const db = conta();
  await assertFails(setDoc(doc(db, "apoio_mensagens/12345678901234567890"), {
    categoria: "sugestao", mensagem: "Mensagem isolada sem quota.", email: "",
    versao: "1.0.0-beta.1", compilacao: "3", plataforma: "Android",
    criadoEm: serverTimestamp(), utilizadorId: "ana", edicao: "BETATESTER_V1",
  }));
  await assertFails(setDoc(doc(db, "apoio_limites/ana"), {
    total: 1, inicioPeriodo: serverTimestamp(), ultimoEnvio: serverTimestamp(),
    ultimaMensagem: "12345678901234567890", edicao: "BETATESTER_V1",
  }));
  await assertFails(enviar(db, "12345678901234567890", { uid: "bruno" }));
});
test("Após o fecho mantém apoio temporário e limpeza da própria conta", async () => {
  const db = conta();
  await assertSucceeds(registar(db, id1));
  await configurar(false, Date.now() - 86400000);
  await assertSucceeds(enviar(db, "12345678901234567890"));
  await assertFails(getDocFromServer(doc(db, "beta_acesso/ana")));
  const docs = await assertSucceeds(getDocs(query(collection(db, "apoio_mensagens"),
    where("utilizadorId", "==", "ana"))));
  assert.equal(docs.size, 1);
  await assertSucceeds(deleteDoc(doc(db, "apoio_mensagens/12345678901234567890")));
  await assertSucceeds(apagarAtivacao(db, id1));
});
test("Apoio deixa de aceitar registos após o prazo de conservação", async () => {
  await configurar(false, Date.now() - 91 * 86400000);
  await assertFails(enviar(conta(), "12345678901234567890"));
});
test("Regras não expõem dados por uma consulta sem filtro de UID", async () => {
  const db = conta();
  await assertSucceeds(enviar(db, "12345678901234567890"));
  await assertFails(getDocs(collection(db, "apoio_mensagens")));
  await assertFails(getDocs(query(collection(conta("bruno"), "apoio_mensagens"),
    where("utilizadorId", "==", "ana"))));
});
