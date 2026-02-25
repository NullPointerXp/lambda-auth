package br.com.challenge.auth;

import com.amazonaws.services.lambda.runtime.Context;
import com.amazonaws.services.lambda.runtime.RequestHandler;

import java.util.HashMap;
import java.util.Map;
import java.util.Optional;

public class AuthHandler implements RequestHandler<Map<String, Object>, Map<String, Object>> {

    private final DbClientRepository repo = new DbClientRepository();
    private final JwtService jwtService = new JwtService();

    @Override
    public Map<String, Object> handleRequest(Map<String, Object> event, Context context) {

        try {
            String body = (String) event.get("body");

            String cpf = JsonAuthentication.extractCpf(body);
            String password = JsonAuthentication.extractPassword(body);

            if (!CpfValidator.isValid(cpf)) {
                context.getLogger().log("BODY RECEBIDO: " + body);
                return apiResponse(400, "{\"message\":\"CPF inválido\"}");
            }

            if (password == null || password.isBlank()) {
                return apiResponse(400, "{\"message\":\"Senha é obrigatória\"}");
            }

            cpf = cpf.replaceAll("\\D", "");

            Optional<DbClientRepository.UserRecord> userOpt = repo.findByDocument(cpf);

            if (userOpt.isEmpty()) {
                return apiResponse(404, "{\"message\":\"Cliente não encontrado\"}");
            }

            DbClientRepository.UserRecord user = userOpt.get();

            if (!repo.verifyPassword(password, user.hashedPassword())) {
                return apiResponse(401, "{\"message\":\"Usuário ou senha inválidos\"}");
            }

            String token = jwtService.generateToken(cpf, user.role());

            return apiResponse(200,
                    "{\"authorized\":true,\"message\":\"Cliente autenticado com sucesso\",\"token\":\"" + token + "\"}"
            );

        } catch (Exception e) {
            context.getLogger().log("Erro AuthHandler: " + e.getMessage());
            return apiResponse(500, "{\"message\":\"Erro interno\"}");
        }
    }

    private Map<String, Object> apiResponse(int statusCode, String jsonBody) {
        Map<String, String> headers = new HashMap<>();
        headers.put("Content-Type", "application/json");

        Map<String, Object> resp = new HashMap<>();
        resp.put("statusCode", statusCode);
        resp.put("headers", headers);
        resp.put("body", jsonBody);

        return resp;
    }
}
