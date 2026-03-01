package br.com.challenge.authorizer;

import java.util.Map;

public class TokenExtractor {

    public static String extractBearerToken(Map<String, String> headers) {
        if (headers == null) return null;

        String auth = headers.getOrDefault("Authorization", headers.get("authorization"));
        if (auth == null) return null;

        if (!auth.startsWith("Bearer ")) return null;

        return auth.substring(7).trim();
    }
}
