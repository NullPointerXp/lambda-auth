package br.com.challenge.auth;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

public class JsonAuthentication {

    private static final ObjectMapper mapper = new ObjectMapper();

    public static String extractCpf(String body) {
        try {
            JsonNode node = mapper.readTree(body);
            JsonNode cpfNode = node.get("cpf");
            return cpfNode != null ? cpfNode.asText() : null;
        } catch (Exception e) {
            return null;
        }
    }

    public static String extractPassword(String body) {
        try {
            JsonNode node = mapper.readTree(body);
            JsonNode passNode = node.get("password");
            return passNode != null ? passNode.asText() : null;
        } catch (Exception e) {
            return null;
        }
    }
}
