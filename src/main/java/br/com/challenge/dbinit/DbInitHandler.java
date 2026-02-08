package br.com.challenge.dbinit;

import com.amazonaws.services.lambda.runtime.Context;
import com.amazonaws.services.lambda.runtime.RequestHandler;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.Statement;
import java.util.Map;

public class DbInitHandler implements RequestHandler<Map<String, Object>, String> {

    @Override
    public String handleRequest(Map<String, Object> input, Context context) {
        String host = System.getenv("DB_HOST");
        String port = System.getenv("DB_PORT");
        String db   = System.getenv("DB_NAME");
        String user = System.getenv("DB_USER");
        String pass = System.getenv("DB_PASSWORD");

        String url = String.format("jdbc:postgresql://%s:%s/%s", host, port, db);

        context.getLogger().log("Connecting to: " + url);

        try (Connection conn = DriverManager.getConnection(url, user, pass);
             Statement stmt = conn.createStatement()) {

            stmt.execute("""
                CREATE TABLE IF NOT EXISTS clientes (
                  id SERIAL PRIMARY KEY,
                  cpf VARCHAR(11) UNIQUE NOT NULL,
                  password VARCHAR(255) NOT NULL,
                  status BOOLEAN NOT NULL DEFAULT TRUE
                );
            """);

            stmt.execute("""
                INSERT INTO clientes (cpf, password, status)
                VALUES ('12345678909', '123', true)
                ON CONFLICT (cpf) DO NOTHING;
            """);

            context.getLogger().log("DB init done!");
            return "DB inicializado com sucesso";

        } catch (Exception e) {
            context.getLogger().log("DB inicialização com erro: " + e.getMessage());
            throw new RuntimeException(e);
        }
    }
}
