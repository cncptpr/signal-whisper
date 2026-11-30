#!/usr/bin/env bash
# Test stub for signal-cli (only used by the NixOS VM test).
# Mimics the JSON layouts of signal-cli 0.13/0.14 for a linked device.
ACCT=""
DATA=""
ARGS=()
ORIG="$*"
while [ $# -gt 0 ]; do
  case "$1" in
    -a) ACCT="$2"; shift 2 ;;
    -d) DATA="$2"; shift 2 ;;
    -o|--output) shift 2 ;;
    *) ARGS+=("$1"); shift ;;
  esac
done
SUB="${ARGS[0]:-}"
case "$SUB" in
  daemon)
    echo "$ORIG" >> /tmp/signal-cli-daemon-starts.txt
    exec python3 - "$0" <<'PY'
import json
import os
import subprocess
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

signal_cli = sys.argv[1]

class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        request = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        if request["method"] == "listGroups":
            result = [
                {"id": "XS8KGw==", "name": "Home"},
                {"id": "T3RoZXI=", "name": "Friends"},
            ]
        elif request["method"] == "send":
            with open("/tmp/send-log.txt", "a") as log:
                log.write("CALL: " + json.dumps(request, separators=(",", ":")) + "\n")
            result = {"timestamp": 1}
        else:
            self.send_error(400)
            return
        body = json.dumps({"jsonrpc": "2.0", "result": result, "id": request.get("id")}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.send_header("Connection", "close")
        self.end_headers()
        for _ in range(4):
            output = subprocess.run([signal_cli, "receive"], capture_output=True, text=True, env=os.environ).stdout
            try:
                messages = json.loads(output)
                if not isinstance(messages, list):
                    messages = [messages]
            except json.JSONDecodeError:
                messages = []
                for line in output.splitlines():
                    try:
                        messages.append(json.loads(line))
                    except json.JSONDecodeError:
                        pass
            for message in messages:
                event = "event: receive\ndata: " + json.dumps(message, separators=(",", ":")) + "\n\n"
                self.wfile.write(event.encode())
                self.wfile.flush()
        self.close_connection = True

    def log_message(self, *_):
        pass

ThreadingHTTPServer(("127.0.0.1", 8080), Handler).serve_forever()
PY
    ;;
  receive)
    if [ ! -e /tmp/receive-done ]; then
      touch /tmp/receive-done
      mkdir -p "$HOME/.local/share/signal-cli/attachments"
      printf 'notreallyaudiodata' > "$HOME/.local/share/signal-cli/attachments/voice-a-id"
      printf 'notreallyaudiodata' > /tmp/voice-b.mp4
      printf 'notreallyaudiodata' > /tmp/voice-own.mp4
      printf 'notreallyaudiodata' > /tmp/voice-long.mp4
      cat <<'JSON'
[
  {
    "envelope": {
      "source": "+491234567890",
      "syncMessage": {
        "sentMessage": {
          "destination": "XS8KGw==",
          "attachments": [
            {"voiceNote": true, "contentType": "audio/mp4", "filename": "voice-note.mp4", "id": "voice-a-id"}
          ]
        }
      }
    }
  },
  {
    "envelope": {
      "source": "+491234567890",
      "sourceName": "Me",
      "syncMessage": {
        "sentMessage": {
          "destination": "+49111111111",
          "attachments": [
            {"voiceNote": true, "contentType": "audio/mp4", "filename": "/tmp/voice-own.mp4"}
          ]
        }
      }
    }
  },
  {
    "envelope": {
      "source": "+491234567890",
      "dataMessage": {
        "groupInfo": {"groupId": "XS8KGw=="},
        "body": "plain text",
        "attachments": []
      }
    }
  },
  {
    "envelope": {
      "source": "+49876543210",
      "sourceName": "Alice",
      "dataMessage": {
        "groupInfo": {"groupId": "T3RoZXI="},
        "attachments": [
          {"voiceNote": true, "contentType": "audio/mp4", "filename": "/tmp/voice-b.mp4"}
        ]
      }
    }
  },
  {
    "envelope": {
      "source": "+49876543210",
      "sourceName": "Alice",
      "dataMessage": {"attachments": [{"voiceNote": true, "contentType": "audio/mp4", "filename": "/tmp/voice-b.mp4"}]}
    }
  },
  {
    "envelope": {
      "source": "+49876543210",
      "dataMessage": {"attachments": [{"voiceNote": true, "contentType": "audio/mp4", "filename": "/tmp/voice-b.mp4"}]}
    }
  },
  {
    "envelope": {
      "source": "+49876543210",
      "dataMessage": {"attachments": [{"voiceNote": true, "contentType": "audio/mp4", "filename": "/tmp/voice-b.mp4"}]}
    }
  },
  {
    "envelope": {
      "source": "+49876543210",
      "dataMessage": {"attachments": [{"voiceNote": true, "contentType": "audio/mp4", "filename": "/tmp/voice-b.mp4"}]}
    }
  },
  {
    "envelope": {
      "source": "+49876543210",
      "dataMessage": {"attachments": [{"voiceNote": true, "contentType": "audio/mp4", "filename": "/tmp/voice-b.mp4"}]}
    }
  },
  {
    "envelope": {
      "source": "+49876543210",
      "dataMessage": {"attachments": [{"voiceNote": true, "contentType": "audio/mp4", "filename": "/tmp/voice-b.mp4"}]}
    }
  },
  {
    "envelope": {
      "source": "+49876543210",
      "sourceName": "Alice",
      "dataMessage": {
        "groupInfo": {"groupId": "XS8KGw=="},
        "attachments": [{"voiceNote": true, "contentType": "audio/mp4", "filename": "voice-note.mp4", "id": "voice-a-id"}]
      }
    }
  },
  {
    "envelope": {
      "source": "+49111111111",
      "dataMessage": {"attachments": [{"voiceNote": true, "contentType": "audio/mp4", "filename": "/tmp/voice-long.mp4"}]}
    }
  }
]
JSON
    elif [ ! -e /tmp/single-object-done ]; then
      printf '%s\n' '{"envelope":{"source":"5644fa3a-e6d1-4b40-af4b-4267bfc758c8","sourceUuid":"5644fa3a-e6d1-4b40-af4b-4267bfc758c8","sourceName":"Hannes","typingMessage":{"action":"STARTED"}},"account":"+491234567890"}'
      touch /tmp/single-object-done
    elif [ ! -e /tmp/ndjson-done ]; then
      printf '%s\n' '{"envelope":{"source":"+49876543210","dataMessage":{"body":"ndjson-check","attachments":[]}},"account":"+491234567890"}'
      printf '%s\n' '{"envelope":{"source":"5644fa3a-e6d1-4b40-af4b-4267bfc758c8","typingMessage":{"action":"STARTED"}},"account":"+491234567890"}'
      touch /tmp/ndjson-done
    else
      printf '[]\n'
    fi
    ;;
  send)
    echo "CALL: $ORIG" >> /tmp/send-log.txt
    cat >> /tmp/send-log.txt
    echo >> /tmp/send-log.txt
    ;;
  link)
    mkdir -p "$DATA/data/${ACCT}"
    printf '[{"path":"%s","environment":"live","number":"%s","uuid":"aaaaaaaa-0000-0000-0000-000000000001"}]\n' "$ACCT" "$ACCT" > "$DATA/data/accounts.json"
    echo "QRCODE-please-scan"
    ;;
  listAccounts)
    echo "$ACCT"
    ;;
  listGroups)
    cat <<'JSON'
[
  {"id":"XS8KGw==","name":"Home"},
  {"id":"T3RoZXI=","name":"Friends"}
]
JSON
    ;;
esac
