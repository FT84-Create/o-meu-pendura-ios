package pt.omeupendura.calendario;

import java.util.Calendar;
import java.util.Date;
import java.util.GregorianCalendar;
import java.util.TimeZone;

final class DatasCalendario {
    private DatasCalendario() {}

    static GregorianCalendar dataUTC(int ano, int mes, int dia) {
        if (ano < 1 || ano > 9999 || mes < 1 || mes > 12 || dia < 1 || dia > 31) {
            throw new IllegalArgumentException("Data inválida");
        }
        GregorianCalendar data = new GregorianCalendar(TimeZone.getTimeZone("UTC"));
        data.setGregorianChange(new Date(Long.MIN_VALUE));
        data.clear();
        data.setLenient(false);
        data.set(ano, mes - 1, dia, 0, 0, 0);
        data.getTimeInMillis(); // valida também dias inexistentes, como 30/02
        return data;
    }

    static long inicio(int ano, int mes, int dia) {
        return dataUTC(ano, mes, dia).getTimeInMillis();
    }

    static long fim(int ano, int mes, int dia) {
        GregorianCalendar data = dataUTC(ano, mes, dia);
        data.add(Calendar.DAY_OF_MONTH, 1);
        return data.getTimeInMillis();
    }
}
