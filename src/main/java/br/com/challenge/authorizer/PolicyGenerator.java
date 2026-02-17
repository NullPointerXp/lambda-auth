package br.com.challenge.authorizer;

import java.util.Collections;
import java.util.HashMap;
import java.util.Map;

public class PolicyGenerator {

    public static Map<String, Object> generate(String effect, String resource) {

        Map<String, Object> statement = new HashMap<>();
        statement.put("Action", "execute-api:Invoke");
        statement.put("Effect", effect);
        statement.put("Resource", resource);

        Map<String, Object> policyDocument = new HashMap<>();
        policyDocument.put("Version", "2012-10-17");
        policyDocument.put("Statement", Collections.singletonList(statement));

        Map<String, Object> authResponse = new HashMap<>();
        authResponse.put("principalId", "user");
        authResponse.put("policyDocument", policyDocument);

        return authResponse;
    }
}
