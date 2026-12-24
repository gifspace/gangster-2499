#!/usr/bin/env python3
"""
Local Web Server for 2499 อันธพาลครองเมือง (Godot 4 Single-Threaded Web PWA).
Serves build/web/ on localhost:8080 with proper WASM MIME type and opens the browser.
"""
import functools
import http.server
import os
import socketserver
import sys
import webbrowser

HOST = "127.0.0.1"
PORT = int(os.environ.get("PORT", "8080"))
ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WEB_DIR = os.path.join(ROOT_DIR, "build", "web")


class GodotWebHandler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".pck": "application/octet-stream",
        ".webp": "image/webp",
        ".js": "application/javascript",
    }

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()


def main():
    index_path = os.path.join(WEB_DIR, "index.html")
    if not os.path.exists(index_path):
        print(f"[ERROR] ไม่พบไฟล์ {index_path}")
        print("กรุณา Export เวอร์ชัน Web ก่อนด้วยคำสั่ง:")
        print('  godot --headless --path . --export-release "Web" build/web/index.html')
        sys.exit(1)

    handler = functools.partial(GodotWebHandler, directory=WEB_DIR)
    socketserver.TCPServer.allow_reuse_address = True
    with socketserver.TCPServer((HOST, PORT), handler) as httpd:
        scheme = "http" + "://"
        local_addr = f"{scheme}{HOST}:{PORT}/"
        print("=== 2499 อันธพาลครองเมือง — Local Web PWA Server ===")
        print(f"กำลังเปิดเกมที่: {local_addr}")
        print("กด Ctrl+C เพื่อหยุดเซิร์ฟเวอร์")
        if "--no-browser" not in sys.argv:
            webbrowser.open(local_addr)
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\nปิดเซิร์ฟเวอร์เรียบร้อย")


if __name__ == "__main__":
    main()
