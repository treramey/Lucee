#!/bin/bash
# Test script for Lucee LSP Server

set -e

HOST="${LSP_HOST:-localhost}"
PORT="${LSP_PORT:-2089}"

echo "Testing Lucee LSP Server at $HOST:$PORT"
echo "=========================================="

# Check if server is reachable
echo -n "Checking if LSP server is listening... "
if nc -z "$HOST" "$PORT" 2>/dev/null; then
    echo "✓ Server is listening"
else
    echo "✗ Server is not reachable"
    exit 1
fi

# Send initialize request
echo -n "Sending initialize request... "

# Create the JSON message
MESSAGE='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":null,"rootUri":"file:///tmp","capabilities":{}}}'
CONTENT_LENGTH=${#MESSAGE}

# Send LSP message with proper headers
RESPONSE=$(echo -e "Content-Length: $CONTENT_LENGTH\r\n\r\n$MESSAGE" | nc "$HOST" "$PORT" | grep -A1 "Content-Length" | tail -1)

if echo "$RESPONSE" | grep -q '"result"'; then
    echo "✓ Initialize successful"
    echo "Response: $RESPONSE"
else
    echo "✗ Initialize failed"
    echo "Response: $RESPONSE"
    exit 1
fi

echo ""
echo "LSP Server is working correctly! ✓"
