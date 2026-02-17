package br.com.challenge.auth;

public class CpfValidator {

    public static boolean isValid(String cpf) {
        if (cpf == null) return false;

        cpf = cpf.replaceAll("\\D", "");

        if (cpf.length() != 11 || isSequence(cpf)) {
            return false;
        }

        try {
            int d1 = calcDigit(cpf, 9, 10);
            int d2 = calcDigit(cpf, 10, 11);

            return cpf.endsWith("" + d1 + d2);
        } catch (Exception e) {
            return false;
        }
    }

    private static int calcDigit(String cpf, int length, int weight) {
        int sum = 0;
        for (int i = 0; i < length; i++) {
            sum += Character.getNumericValue(cpf.charAt(i)) * weight--;
        }
        int result = (sum * 10) % 11;
        return (result == 10) ? 0 : result;
    }

    private static boolean isSequence(String cpf) {

        for (int i = 1; i < cpf.length(); i++) {
            if (cpf.charAt(i) != cpf.charAt(0)) return false;
        }
        return true;
    }

}
