package br.com.challenge.auth;

import com.auth0.jwt.JWT;
import com.auth0.jwt.algorithms.Algorithm;

import java.time.Instant;
import java.util.Date;

public class JwtService {

    private static final String JWT_SECRET = System.getenv("JWT_SECRET") != null
            ? System.getenv("JWT_SECRET")
            : "dev-secret";

    private static final String ISSUER = "siaes-api";
    private static final long EXP_SECONDS = 3600;

    private final Algorithm algorithm = Algorithm.HMAC256(JWT_SECRET);

    public String generateToken(String login, String role) {
        Instant now = Instant.now();

        return JWT.create()
                .withIssuer(ISSUER)
                .withSubject(login)
                .withClaim("login", login)
                .withClaim("role", role)
                .withIssuedAt(Date.from(now))
                .withExpiresAt(Date.from(now.plusSeconds(EXP_SECONDS)))
                .sign(algorithm);
    }
}
