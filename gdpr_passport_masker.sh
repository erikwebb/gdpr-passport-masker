#!/bin/zsh

# Dynamically resolve script directory even when executed via symlink
SCRIPT_DIR="${0:A:h}"

# CLI flags: help
if [[ "$1" == "-h" || "$1" == "--help" ]]; then
    echo "Usage: secure_passport [FILE_PATH] [HOTEL_NAME]"
    echo ""
    echo "Securely redacts MRZ and applies anti-tamper check-in watermarks to passport scans."
    echo ""
    echo "Arguments:"
    echo "  FILE_PATH    Path to passport scan/photo (PNG, JPG, HEIC, PDF). If omitted,"
    echo "               uses currently selected item in macOS Finder."
    echo "  HOTEL_NAME   Name of accommodation (Default: 'Grand Hotel Berlin')."
    echo ""
    echo "Examples:"
    echo "  secure_passport"
    echo "  secure_passport ~/Documents/passport.pdf \"Grand Hotel Berlin\""
    exit 0
fi

FILE_PATH="$1"
HOTEL_NAME="$2"

# 1. Determine file path:
# a) From CLI argument $1
# b) If no argument, from current Finder selection (if an image/PDF is selected)
if [ -z "$FILE_PATH" ]; then
    FILE_PATH=$(osascript -e '
    tell application "Finder"
        activate
        set currentSelection to selection
        if currentSelection is not {} then
            try
                set firstItem to item 1 of currentSelection
                set fileExt to name extension of firstItem
                if fileExt is in {"png", "jpg", "jpeg", "heic", "tiff", "pdf", "PNG", "JPG", "JPEG", "HEIC"} then
                    return POSIX path of (firstItem as alias)
                end if
            end try
        end if
    end tell
    return ""
    ' 2>/dev/null)
fi

# 2. If still no file selected or found:
# Gracefully open the online web application or local HTML
if [ -z "$FILE_PATH" ] || [ ! -f "$FILE_PATH" ]; then
    echo "[+] No file specified. Opening GDPR Passport Masker in your browser..."
    if [ -f "$SCRIPT_DIR/index.html" ]; then
        open "https://erikwebb.github.io/gdpr-passport-masker/" 2>/dev/null || open "$SCRIPT_DIR/index.html"
    else
        open "https://erikwebb.github.io/gdpr-passport-masker/"
    fi
    exit 0
fi

echo "[+] Target File: $FILE_PATH"

# 3. Determine Hotel Name (interactive prompt with default if running in terminal)
if [ -z "$HOTEL_NAME" ]; then
    if [ -t 0 ]; then
        print -n "Enter the Hotel/Apartment Name [Default: Grand Hotel Berlin]: "
        read HOTEL_NAME
    fi
    if [ -z "$HOTEL_NAME" ]; then
        HOTEL_NAME="Grand Hotel Berlin"
    fi
fi

echo "[+] Hotel / Accommodation: $HOTEL_NAME"

# Check Python 3 availability
if ! command -v python3 &>/dev/null; then
    echo "[-] Python 3 not found. Opening GDPR Passport Masker in your browser..."
    open "https://erikwebb.github.io/gdpr-passport-masker/"
    exit 0
fi

echo "[+] Launching GDPR Passport Masker web interface..."

# 4. Launch ephemeral local Python bridge with secure one-time session token
python3 - "$FILE_PATH" "$HOTEL_NAME" "$SCRIPT_DIR" << 'PYEOF'
import http.server
import socketserver
import json
import base64
import mimetypes
import os
import secrets
import sys
import threading
import time
import urllib.parse
import webbrowser

file_path = sys.argv[1] if len(sys.argv) > 1 else ""
hotel_name = sys.argv[2] if len(sys.argv) > 2 else ""
script_dir = sys.argv[3] if len(sys.argv) > 3 else os.getcwd()

auth_token = secrets.token_urlsafe(16)
payload = None
if file_path and os.path.isfile(file_path):
    ext = os.path.splitext(file_path)[1].lower()
    if ext == '.heic':
        mime_type = 'image/heic'
    elif ext == '.pdf':
        mime_type = 'application/pdf'
    elif ext in ('.jpg', '.jpeg'):
        mime_type = 'image/jpeg'
    elif ext == '.png':
        mime_type = 'image/png'
    elif ext == '.webp':
        mime_type = 'image/webp'
    else:
        mime_type = mimetypes.guess_type(file_path)[0] or 'application/octet-stream'

    with open(file_path, 'rb') as f:
        file_bytes = f.read()

    payload = {
        'fileName': os.path.basename(file_path),
        'mimeType': mime_type,
        'hotelName': hotel_name,
        'base64': base64.b64encode(file_bytes).decode('utf-8')
    }

consumed = False

class PreloadHandler(http.server.BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        pass # Suppress HTTP access logs for clean terminal output

    def do_GET(self):
        global consumed
        parsed = urllib.parse.urlparse(self.path)
        qs = urllib.parse.parse_qs(parsed.query)

        if parsed.path == '/api/preload':
            req_token = qs.get('token', [''])[0]
            if not req_token or req_token != auth_token or consumed:
                self.send_response(403)
                self.send_header('Content-Type', 'text/plain')
                self.end_headers()
                self.wfile.write(b'Access Denied / Invalid or Expired Token')
                return

            if payload:
                consumed = True
                body = json.dumps(payload).encode('utf-8')
                self.send_response(200)
                self.send_header('Content-Type', 'application/json')
                self.send_header('Content-Length', str(len(body)))
                self.end_headers()
                self.wfile.write(body)
            else:
                self.send_response(404)
                self.end_headers()

            # Shutdown server 2 seconds after preload is retrieved
            threading.Thread(target=lambda: (time.sleep(2), httpd.shutdown()), daemon=True).start()
            return

        if parsed.path in ('/', '/index.html'):
            index_path = os.path.join(script_dir, 'index.html')
            if os.path.isfile(index_path):
                with open(index_path, 'rb') as f:
                    content = f.read()
                self.send_response(200)
                self.send_header('Content-Type', 'text/html; charset=utf-8')
                self.send_header('Content-Length', str(len(content)))
                self.end_headers()
                self.wfile.write(content)
                return

        self.send_response(404)
        self.send_header('Content-Type', 'text/plain')
        self.end_headers()
        self.wfile.write(b'Not Found')

httpd = socketserver.TCPServer(('127.0.0.1', 0), PreloadHandler)
port = httpd.server_address[1]

# Safety timer: shut down after 60 seconds if untouched
threading.Timer(60.0, httpd.shutdown).start()

query = {"preload": "1", "token": auth_token}
if hotel_name:
    query["hotel"] = hotel_name
url = f"http://127.0.0.1:{port}/?" + urllib.parse.urlencode(query)

print(f"[+] Loaded scan in browser: {url}", flush=True)
webbrowser.open(url)

try:
    httpd.serve_forever()
except KeyboardInterrupt:
    pass
finally:
    httpd.server_close()
    print("[+] Bridge complete. Redaction active in your browser!")
PYEOF
