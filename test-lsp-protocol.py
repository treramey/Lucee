#!/usr/bin/env python3
"""
Test script for Lucee LSP Server
Tests the LSP protocol implementation without requiring Docker
"""

import socket
import json
import sys
import time

class LSPClient:
    def __init__(self, host='localhost', port=2089):
        self.host = host
        self.port = port
        self.socket = None

    def connect(self, timeout=5):
        """Connect to the LSP server"""
        try:
            self.socket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            self.socket.settimeout(timeout)
            self.socket.connect((self.host, self.port))
            print(f"✓ Connected to {self.host}:{self.port}")
            return True
        except Exception as e:
            print(f"✗ Failed to connect to {self.host}:{self.port}: {e}")
            return False

    def send_message(self, message_dict):
        """Send an LSP message"""
        message = json.dumps(message_dict)
        content = f"Content-Length: {len(message)}\r\n\r\n{message}"

        print(f"\n→ Sending: {message_dict.get('method', 'response')}")
        print(f"  Message: {message[:100]}...")

        self.socket.sendall(content.encode('utf-8'))

    def receive_message(self):
        """Receive an LSP message"""
        # Read headers
        header = b''
        while b'\r\n\r\n' not in header:
            chunk = self.socket.recv(1)
            if not chunk:
                return None
            header += chunk

        # Parse Content-Length
        header_str = header.decode('utf-8')
        content_length = None
        for line in header_str.split('\r\n'):
            if line.startswith('Content-Length:'):
                content_length = int(line.split(':')[1].strip())
                break

        if content_length is None:
            print("✗ No Content-Length header found")
            return None

        # Read message body
        body = b''
        while len(body) < content_length:
            chunk = self.socket.recv(content_length - len(body))
            if not chunk:
                break
            body += chunk

        message = json.loads(body.decode('utf-8'))
        print(f"\n← Received: {message.get('result', message.get('error', 'notification'))}")
        print(f"  Message: {json.dumps(message, indent=2)[:200]}...")

        return message

    def close(self):
        """Close the connection"""
        if self.socket:
            self.socket.close()
            print("\n✓ Connection closed")

def test_initialize(client):
    """Test the initialize request"""
    print("\n" + "="*60)
    print("TEST 1: Initialize Request")
    print("="*60)

    request = {
        "jsonrpc": "2.0",
        "id": 1,
        "method": "initialize",
        "params": {
            "processId": None,
            "rootUri": "file:///tmp/test",
            "capabilities": {}
        }
    }

    client.send_message(request)
    response = client.receive_message()

    if response:
        # Validate response structure
        assert "jsonrpc" in response, "Missing jsonrpc field"
        assert response["jsonrpc"] == "2.0", "Invalid jsonrpc version"
        assert "id" in response, "Missing id field"
        assert response["id"] == 1, "ID mismatch"

        if "result" in response:
            result = response["result"]
            assert "capabilities" in result, "Missing capabilities"
            print("✓ Server capabilities:")
            print(f"  - textDocumentSync: {result['capabilities'].get('textDocumentSync')}")
            print(f"  - completionProvider: {result['capabilities'].get('completionProvider')}")
            print(f"  - hoverProvider: {result['capabilities'].get('hoverProvider')}")
            print(f"  - definitionProvider: {result['capabilities'].get('definitionProvider')}")
            print("\n✓ Initialize test PASSED")
            return True
        else:
            print(f"✗ Error in response: {response.get('error')}")
            return False

    print("✗ Initialize test FAILED")
    return False

def test_completion(client):
    """Test the completion request"""
    print("\n" + "="*60)
    print("TEST 2: Completion Request")
    print("="*60)

    request = {
        "jsonrpc": "2.0",
        "id": 2,
        "method": "textDocument/completion",
        "params": {
            "textDocument": {
                "uri": "file:///tmp/test.cfc"
            },
            "position": {
                "line": 0,
                "character": 0
            }
        }
    }

    client.send_message(request)
    response = client.receive_message()

    if response and "result" in response:
        result = response["result"]
        if "items" in result:
            print(f"✓ Received {len(result['items'])} completion items")
            for item in result['items'][:3]:
                print(f"  - {item.get('label')}: {item.get('detail')}")
            print("\n✓ Completion test PASSED")
            return True

    print("✗ Completion test FAILED")
    return False

def test_hover(client):
    """Test the hover request"""
    print("\n" + "="*60)
    print("TEST 3: Hover Request")
    print("="*60)

    request = {
        "jsonrpc": "2.0",
        "id": 3,
        "method": "textDocument/hover",
        "params": {
            "textDocument": {
                "uri": "file:///tmp/test.cfc"
            },
            "position": {
                "line": 0,
                "character": 0
            }
        }
    }

    client.send_message(request)
    response = client.receive_message()

    if response and "result" in response:
        result = response["result"]
        if "contents" in result:
            print(f"✓ Hover info: {result['contents'].get('value', '')[:50]}...")
            print("\n✓ Hover test PASSED")
            return True

    print("✗ Hover test FAILED")
    return False

def test_invalid_method(client):
    """Test an invalid method"""
    print("\n" + "="*60)
    print("TEST 4: Invalid Method (Error Handling)")
    print("="*60)

    request = {
        "jsonrpc": "2.0",
        "id": 4,
        "method": "textDocument/invalidMethod",
        "params": {}
    }

    client.send_message(request)
    response = client.receive_message()

    if response and "error" in response:
        error = response["error"]
        print(f"✓ Received expected error: {error.get('message')}")
        print(f"  Error code: {error.get('code')}")
        print("\n✓ Error handling test PASSED")
        return True

    print("✗ Error handling test FAILED")
    return False

def test_shutdown(client):
    """Test the shutdown request"""
    print("\n" + "="*60)
    print("TEST 5: Shutdown Request")
    print("="*60)

    request = {
        "jsonrpc": "2.0",
        "id": 5,
        "method": "shutdown",
        "params": {}
    }

    client.send_message(request)
    response = client.receive_message()

    if response and "result" in response:
        print("✓ Shutdown acknowledged")
        print("\n✓ Shutdown test PASSED")
        return True

    print("✗ Shutdown test FAILED")
    return False

def main():
    """Run all tests"""
    import argparse

    parser = argparse.ArgumentParser(description='Test Lucee LSP Server')
    parser.add_argument('--host', default='localhost', help='LSP server host')
    parser.add_argument('--port', type=int, default=2089, help='LSP server port')
    args = parser.parse_args()

    print("="*60)
    print("Lucee LSP Server Test Suite")
    print("="*60)
    print(f"Target: {args.host}:{args.port}")

    client = LSPClient(args.host, args.port)

    # Check if server is reachable
    if not client.connect():
        print("\n" + "="*60)
        print("CANNOT CONNECT TO LSP SERVER")
        print("="*60)
        print("\nPlease ensure the server is running:")
        print("  docker-compose -f docker-compose.lsp.yml up -d")
        print(f"\nOr check if port {args.port} is open:")
        print(f"  nc -zv {args.host} {args.port}")
        sys.exit(1)

    try:
        results = []

        # Run tests
        results.append(("Initialize", test_initialize(client)))
        time.sleep(0.5)

        results.append(("Completion", test_completion(client)))
        time.sleep(0.5)

        results.append(("Hover", test_hover(client)))
        time.sleep(0.5)

        results.append(("Invalid Method", test_invalid_method(client)))
        time.sleep(0.5)

        results.append(("Shutdown", test_shutdown(client)))

        # Summary
        print("\n" + "="*60)
        print("TEST SUMMARY")
        print("="*60)

        passed = sum(1 for _, result in results if result)
        total = len(results)

        for test_name, result in results:
            status = "✓ PASS" if result else "✗ FAIL"
            print(f"{status:8} {test_name}")

        print(f"\nTotal: {passed}/{total} tests passed")

        if passed == total:
            print("\n🎉 ALL TESTS PASSED!")
            sys.exit(0)
        else:
            print(f"\n⚠️  {total - passed} test(s) failed")
            sys.exit(1)

    except Exception as e:
        print(f"\n✗ Test suite error: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)
    finally:
        client.close()

if __name__ == '__main__':
    main()
