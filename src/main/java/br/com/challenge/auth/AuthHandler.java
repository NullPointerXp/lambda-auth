package br.com.challenge.auth;

import com.amazonaws.services.lambda.runtime.Context;
import com.amazonaws.services.lambda.runtime.RequestHandler;
import com.amazonaws.services.lambda.runtime.events.APIGatewayProxyRequestEvent;
import com.amazonaws.services.lambda.runtime.events.APIGatewayProxyResponseEvent;
import com.fasterxml.jackson.databind.ObjectMapper;

import java.util.Map;

import java.util.Optional;

public class AuthHandler implements RequestHandler<APIGatewayProxyRequestEvent, APIGatewayProxyResponseEvent> {

    private final DbClientRepository repo = new DbClientRepository();
    private final JwtService jwtService = new JwtService();
    private final ObjectMapper mapper = new ObjectMapper();

    @Override
    public APIGatewayProxyResponseEvent handleRequest(APIGatewayProxyRequestEvent event, Context context) {

        try {
            String body = event.getBody();

            String cpf = JsonAuthentication.extractCpf(body);
            String password = JsonAuthentication.extractPassword(body);

            if (!CpfValidator.isValid(cpf)) {
                context.getLogger().log("BODY RECEBIDO: " + body);
                return apiResponse(400, mapper.writeValueAsString(Map.of("message", "CPF inválido")));
            }

            if (password == null || password.isBlank()) {
                return apiResponse(400, mapper.writeValueAsString(Map.of("message", "Senha é obrigatória")));
            }

            cpf = cpf.replaceAll("\\D", "");

            Optional<DbClientRepository.UserRecord> userOpt = repo.findByDocument(cpf);

            if (userOpt.isEmpty()) {
                return apiResponse(404, mapper.writeValueAsString(Map.of("message", "Cliente não encontrado")));
            }

            DbClientRepository.UserRecord user = userOpt.get();

            if (!repo.verifyPassword(password, user.hashedPassword())) {
                return apiResponse(401, mapper.writeValueAsString(Map.of("message", "Usuário ou senha inválidos")));
            }

            String token = jwtService.generateToken(user.login(), user.role());

            return apiResponse(200, mapper.writeValueAsString(Map.of(
                    "authorized", true,
                    "message", "Cliente autenticado com sucesso",
                    "token", token
            )));

        } catch (Exception e) {
            context.getLogger().log("Erro AuthHandler: " + e.getMessage());
            return apiResponse(500, jsonError("Erro interno"));
        }
    }

    private APIGatewayProxyResponseEvent apiResponse(int statusCode, String jsonBody) {
        return new APIGatewayProxyResponseEvent()
                .withStatusCode(statusCode)
                .withHeaders(Map.of("Content-Type", "application/json"))
                .withBody(jsonBody);
    }

    private String jsonError(String message) {
        try {
            return mapper.writeValueAsString(Map.of("message", message));
        } catch (Exception e) {
            return "{\"message\":\"" + message + "\"}";
        }
    }
}
