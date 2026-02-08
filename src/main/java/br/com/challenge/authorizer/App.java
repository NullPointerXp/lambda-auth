package br.com.challenge.authorizer;

import com.amazonaws.services.lambda.runtime.Context;
import com.amazonaws.services.lambda.runtime.RequestHandler;
import com.auth0.jwt.JWTVerifier;
import com.auth0.jwt.JWT;
import com.auth0.jwt.algorithms.Algorithm;

import java.util.Map;

public class App implements RequestHandler<Map<String, Object>, Map<String, Object>>{

    private static final String JWT_SECRET = System.getenv("JWT_SECRET") != null
            ? System.getenv("JWT_SECRET")
            : "dev-secret";

    private static final String ISSUER = "lambda-auth";

    @Override
    public Map<String, Object> handleRequest(Map<String, Object> event, Context context) {

        String methodArn = (String) event.get("methodArn");
        Map<String, String> headers = (Map<String, String>) event.get("headers");

        String token = TokenExtractor.extractBearerToken(headers);
        if (token == null) return PolicyGenerator.generate("Deny", methodArn);

        try {
            JWTVerifier verifier = JWT.require(Algorithm.HMAC256(JWT_SECRET))
                    .withIssuer(ISSUER)
                    .build();

            verifier.verify(token);

            return PolicyGenerator.generate("Allow", methodArn);

        } catch (Exception e) {
            context.getLogger().log("JWT inválido: " + e.getMessage());
            return PolicyGenerator.generate("Deny", methodArn);
        }
    }

}
