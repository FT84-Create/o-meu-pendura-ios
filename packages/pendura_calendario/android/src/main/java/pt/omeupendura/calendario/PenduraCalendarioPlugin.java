package pt.omeupendura.calendario;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.provider.CalendarContract;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

public final class PenduraCalendarioPlugin implements FlutterPlugin, ActivityAware,
        MethodChannel.MethodCallHandler {
    private MethodChannel canal;
    private Activity activity;

    @Override public void onAttachedToEngine(FlutterPluginBinding binding) {
        canal = new MethodChannel(binding.getBinaryMessenger(), "pt.omeupendura/calendario");
        canal.setMethodCallHandler(this);
    }
    @Override public void onDetachedFromEngine(FlutterPluginBinding binding) {
        canal.setMethodCallHandler(null);
        canal = null;
    }
    @Override public void onAttachedToActivity(ActivityPluginBinding binding) {
        activity = binding.getActivity();
    }
    @Override public void onReattachedToActivityForConfigChanges(ActivityPluginBinding binding) {
        activity = binding.getActivity();
    }
    @Override public void onDetachedFromActivityForConfigChanges() { activity = null; }
    @Override public void onDetachedFromActivity() { activity = null; }

    @Override public void onMethodCall(MethodCall call, MethodChannel.Result result) {
        if (!call.method.equals("abrir")) { result.notImplemented(); return; }
        if (activity == null) {
            result.error("SEM_ATIVIDADE", "Abre a app antes de adicionar o evento.", null);
            return;
        }
        String titulo = call.argument("titulo");
        String descricao = call.argument("descricao");
        Number ano = call.argument("ano"), mes = call.argument("mes"), dia = call.argument("dia");
        if (titulo == null || titulo.trim().isEmpty() || ano == null || mes == null || dia == null) {
            result.error("DADOS_INVALIDOS", "Faltam os dados do evento.", null);
            return;
        }
        try {
            Intent evento = new Intent(Intent.ACTION_INSERT).setData(CalendarContract.Events.CONTENT_URI);
            evento.putExtra(CalendarContract.Events.TITLE, titulo);
            evento.putExtra(CalendarContract.Events.DESCRIPTION, descricao);
            evento.putExtra(CalendarContract.EXTRA_EVENT_ALL_DAY, true);
            evento.putExtra(CalendarContract.Events.EVENT_TIMEZONE, "UTC");
            evento.putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME,
                    DatasCalendario.inicio(ano.intValue(), mes.intValue(), dia.intValue()));
            evento.putExtra(CalendarContract.EXTRA_EVENT_END_TIME,
                    DatasCalendario.fim(ano.intValue(), mes.intValue(), dia.intValue()));
            if (evento.resolveActivity(activity.getPackageManager()) == null) {
                result.success("indisponivel");
                return;
            }
            activity.startActivity(evento);
            result.success("aberto"); // não confirma que a pessoa guardou o evento
        } catch (ActivityNotFoundException | SecurityException e) {
            result.success("indisponivel");
        } catch (IllegalArgumentException e) {
            result.error("DADOS_INVALIDOS", "A data do evento é inválida.", null);
        }
    }
}
