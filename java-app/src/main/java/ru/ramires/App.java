package ru.ramires;

import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;

public class App {
    public static void main(String[] args) throws Exception {
        HttpServer server = HttpServer.create(new InetSocketAddress(8080), 0);
        server.createContext("/", request -> {
            byte[] page = "Java работает! Сборка через Terraform homework.\n".getBytes(StandardCharsets.UTF_8);
            request.getResponseHeaders().set("Content-Type", "text/plain; charset=utf-8");
            request.sendResponseHeaders(200, page.length);
            try (var output = request.getResponseBody()) {
                output.write(page);
            }
        });
        server.start();
    }
}

