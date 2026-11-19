import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:url_launcher/url_launcher.dart';

Future<void> openSwaggerInBrowser() async {
  try {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    final url = Uri.parse('http://127.0.0.1:$port');
    print('Сервер запущен на $url');

    final js = await rootBundle.loadString('assets/swagger/swagger-ui-bundle.js');
    final css = await rootBundle.loadString('assets/swagger/swagger-ui.css');
    final yaml = await rootBundle.loadString('docs/openapi.yaml');

    // Конвертируем в байты заранее
    final jsBytes = utf8.encode(js);
    final cssBytes = utf8.encode(css);
    final yamlBytes = utf8.encode(yaml);

    print('--- ПРОВЕРКА АССЕТОВ ---');
    print('Размер JS: ${jsBytes.length} байт');
    print('------------------------');

    server.listen((HttpRequest request) async {
      final path = request.uri.path;
      request.response.headers.add('Access-Control-Allow-Origin', '*');
      request.response.headers.add('Cache-Control', 'no-store, no-cache, must-revalidate');

      try {
                if (path == '/') {
          final html = '''
            <!DOCTYPE html>
            <html>
            <head>
              <title>API Documentation</title>
              <link rel="stylesheet" type="text/css" href="/style.css" />
              <style>html { box-sizing: border-box; overflow-y: scroll; } body { margin:0; background: #fafafa; }</style>
            </head>
            <body>
              <div id="swagger-ui"></div>
              <!-- Добавили onerror, чтобы поймать блокировку скрипта -->
              <script src="/app.js" onerror="document.getElementById('swagger-ui').innerHTML='<h2 style=\\'color:red;padding:20px;\\'>Браузер заблокировал загрузку app.js (Антивирус/Расширение)</h2>'"></script>
              <script>
                window.addEventListener('load', function() {
                  // Проверяем ОБА имени: SwaggerUIBundle (v5) и SwaggerUI (v4)
                  const ui = typeof SwaggerUIBundle !== 'undefined' ? SwaggerUIBundle : (typeof SwaggerUI !== 'undefined' ? SwaggerUI : null);
                  
                  if(!ui) {
                    document.getElementById('swagger-ui').innerHTML = 
                      '<h2 style="color:red; padding: 20px;">Ошибка: Скрипт загрузился, но переменная Swagger не найдена.</h2>';
                    return;
                  }
                  ui({ dom_id: '#swagger-ui', url: '/spec.yaml' });
                });
              </script>
            </body>
            </html>
          ''';
          final htmlBytes = utf8.encode(html);
          request.response.headers.contentType = ContentType.html;
          request.response.headers.contentLength = htmlBytes.length;
          request.response.add(htmlBytes);
          
        } else if (path == '/app.js') {
          request.response.headers.contentType = ContentType('application', 'javascript', charset: 'utf-8');
          request.response.headers.contentLength = jsBytes.length;
          request.response.add(jsBytes);
          
        } else if (path == '/style.css') {
          request.response.headers.contentType = ContentType('text', 'css', charset: 'utf-8');
          request.response.headers.contentLength = cssBytes.length;
          request.response.add(cssBytes);
          
        } else if (path == '/spec.yaml') {
          request.response.headers.contentType = ContentType('text', 'yaml', charset: 'utf-8');
          request.response.headers.contentLength = yamlBytes.length;
          request.response.add(yamlBytes);
          
        } else if (path == '/favicon.ico') {
          request.response.statusCode = HttpStatus.noContent;
        } else {
          request.response.statusCode = HttpStatus.notFound;
        }
      } catch (e) {
        print('Ошибка сервера: $e');
      } finally {
        await request.response.close();
      }
    });

    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      print('Скопируйте ссылку вручную: $url');
    }
  } catch (e) {
    print('Ошибка при запуске сервера: $e');
  }
}