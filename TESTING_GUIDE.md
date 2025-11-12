# Lucee LSP Server - Testing Guide

This guide provides comprehensive testing procedures for the Lucee LSP Server implementation.

## Quick Start

```bash
# 1. Start the LSP server
docker-compose -f docker-compose.lsp.yml up -d

# 2. Run the automated test suite
./test-lsp-protocol.py

# OR use the bash-based test
./test-lsp-manual.sh

# 3. Check logs
docker-compose -f docker-compose.lsp.yml logs -f
```

## Testing Methods

### Method 1: Python Test Suite (Recommended)

The Python test suite provides comprehensive protocol testing with detailed output.

**Prerequisites:**
- Python 3.6+
- Running LSP server

**Usage:**
```bash
# Run all tests against local server
./test-lsp-protocol.py

# Test against remote server
./test-lsp-protocol.py --host 192.168.1.100 --port 2089
```

**Tests Included:**
1. ✓ Initialize request and capability negotiation
2. ✓ Completion request with sample items
3. ✓ Hover information request
4. ✓ Invalid method error handling
5. ✓ Shutdown request

**Expected Output:**
```
============================================================
Lucee LSP Server Test Suite
============================================================
Target: localhost:2089

✓ Connected to localhost:2089

============================================================
TEST 1: Initialize Request
============================================================

→ Sending: initialize
  Message: {"jsonrpc": "2.0", "id": 1, "method": "initialize"...

← Received: {...}
  Message: {
  "jsonrpc": "2.0",
  "id": 1,
  "result": {
    "capabilities": {
      "textDocumentSync": 1,
      ...

✓ Server capabilities:
  - textDocumentSync: 1
  - completionProvider: {'resolveProvider': False, ...}
  - hoverProvider: True
  - definitionProvider: True

✓ Initialize test PASSED

...

============================================================
TEST SUMMARY
============================================================
✓ PASS   Initialize
✓ PASS   Completion
✓ PASS   Hover
✓ PASS   Invalid Method
✓ PASS   Shutdown

Total: 5/5 tests passed

🎉 ALL TESTS PASSED!
```

---

### Method 2: Bash Test Suite

Simple bash-based tests using netcat for environments without Python.

**Prerequisites:**
- `nc` (netcat)
- Running LSP server

**Usage:**
```bash
# Run tests
./test-lsp-manual.sh

# Test remote server
./test-lsp-manual.sh 192.168.1.100 2089
```

**Expected Output:**
```
========================================================
Lucee LSP Server - Manual Test Suite
========================================================
Target: localhost:2089

Test 1: Checking if LSP server is reachable...
  ✓ Server is listening on localhost:2089
✓ PASSED

Test 2: Sending LSP initialize request...
  ✓ Received response from server
  ✓ Response contains result
  ✓ Response contains capabilities

  Server Capabilities:
    - textDocumentSync:1
    - hoverProvider:true
    - completionProvider:{...}
✓ PASSED

...

========================================================
TEST SUMMARY
========================================================
Passed: 5/5
Failed: 0/5

🎉 ALL TESTS PASSED!
```

---

### Method 3: Manual Testing with Netcat

For low-level protocol debugging, you can manually send messages using netcat.

**Step 1: Connect to server**
```bash
nc localhost 2089
```

**Step 2: Send initialize request** (paste as one line)
```
Content-Length: 118

{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":null,"rootUri":"file:///tmp","capabilities":{}}}
```

**Expected Response:**
```
Content-Length: 267

{"jsonrpc":"2.0","id":1,"result":{"capabilities":{"textDocumentSync":1,"completionProvider":{"resolveProvider":false,"triggerCharacters":[".","#"]},"hoverProvider":true,"definitionProvider":true,"referencesProvider":true},"serverInfo":{"name":"Lucee LSP Server","version":"0.1.0"}}}
```

**Step 3: Send completion request**
```
Content-Length: 150

{"jsonrpc":"2.0","id":2,"method":"textDocument/completion","params":{"textDocument":{"uri":"file:///test.cfc"},"position":{"line":0,"character":0}}}
```

**Step 4: Press Ctrl+C to exit**

---

### Method 4: Simple Connectivity Test

Quick check if the server is running:

```bash
# Check if port is open
nc -zv localhost 2089

# Or use telnet
telnet localhost 2089

# Or use curl (won't work properly but shows connection)
curl -v telnet://localhost:2089
```

---

## Docker Testing Workflow

### Full Integration Test

```bash
# 1. Build the image
docker build -f Dockerfile.lsp -t lucee-lsp:test .

# 2. Run the container
docker run -d \
  -p 8080:8080 \
  -p 2089:2089 \
  -e LUCEE_LSP_ENABLED=true \
  --name lucee-lsp-test \
  lucee-lsp:test

# 3. Wait for startup (watch logs)
docker logs -f lucee-lsp-test

# Look for these log messages:
# - LSPEndpointFactory Starting
# - LSPEndpointFactory Initialized
# - LSP server port: 2089
# - LSP server started

# 4. Run tests
./test-lsp-protocol.py

# 5. Clean up
docker stop lucee-lsp-test
docker rm lucee-lsp-test
```

### Using Docker Compose

```bash
# 1. Start services
docker-compose -f docker-compose.lsp.yml up -d

# 2. Check status
docker-compose -f docker-compose.lsp.yml ps

# 3. View logs
docker-compose -f docker-compose.lsp.yml logs -f

# 4. Run tests
./test-lsp-protocol.py

# 5. Stop services
docker-compose -f docker-compose.lsp.yml down
```

---

## Troubleshooting Tests

### Test Fails: "Cannot connect to LSP server"

**Problem:** Server not running or port not accessible

**Solutions:**
1. Check if server is running:
   ```bash
   docker-compose -f docker-compose.lsp.yml ps
   ```

2. Check if port is listening:
   ```bash
   docker exec lucee-lsp netstat -tlnp | grep 2089
   ```

3. Check if LUCEE_LSP_ENABLED is set:
   ```bash
   docker exec lucee-lsp env | grep LUCEE_LSP
   ```

4. Check Lucee logs:
   ```bash
   docker logs lucee-lsp 2>&1 | grep -i lsp
   ```

### Test Fails: "No response received"

**Problem:** Server not responding to requests

**Solutions:**
1. Check if LSP component loaded:
   ```bash
   docker exec lucee-lsp ls -la /usr/local/tomcat/webapps/ROOT/WEB-INF/lucee/context/org/lucee/cfml/lsp/
   ```

2. Check for Java exceptions:
   ```bash
   docker logs lucee-lsp 2>&1 | grep -i exception
   ```

3. Increase timeout and retry:
   ```bash
   ./test-lsp-protocol.py --timeout 10
   ```

### Test Fails: "Invalid response format"

**Problem:** Server returning malformed JSON

**Solutions:**
1. Check CFC syntax:
   ```bash
   # Validate LSPEndpoint.cfc syntax
   docker exec lucee-lsp cat /usr/local/tomcat/webapps/ROOT/WEB-INF/lucee/context/org/lucee/cfml/lsp/LSPEndpoint.cfc
   ```

2. Enable debug logging:
   ```bash
   docker exec lucee-lsp tail -f /usr/local/tomcat/logs/catalina.out
   ```

### Port Already in Use

**Problem:** Another service is using port 2089

**Solutions:**
1. Find what's using the port:
   ```bash
   lsof -i :2089
   # Or on Linux:
   netstat -tlnp | grep 2089
   ```

2. Use a different port:
   ```bash
   # Edit docker-compose.lsp.yml
   environment:
     - LUCEE_LSP_PORT=9999
   ports:
     - "9999:9999"

   # Then test with custom port
   ./test-lsp-protocol.py --port 9999
   ```

---

## Performance Testing

### Load Testing with Multiple Requests

```bash
# Send 100 completion requests
for i in {1..100}; do
  echo "Request $i"
  echo 'Content-Length: 150\r\n\r\n{"jsonrpc":"2.0","id":'$i',"method":"textDocument/completion","params":{"textDocument":{"uri":"file:///test.cfc"},"position":{"line":0,"character":0}}}' | nc localhost 2089 > /dev/null
  sleep 0.1
done
```

### Concurrent Connection Test

```bash
# Test with multiple concurrent connections
for i in {1..10}; do
  (
    echo 'Content-Length: 118\r\n\r\n{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":null,"rootUri":"file:///tmp","capabilities":{}}}' | nc localhost 2089
  ) &
done
wait
```

---

## IDE Integration Testing

### Visual Studio Code

1. **Install a generic LSP client** (or create custom extension)

2. **Configure settings.json:**
```json
{
  "lucee-lsp.server": {
    "host": "localhost",
    "port": 2089
  },
  "lucee-lsp.trace.server": "verbose"
}
```

3. **Test Features:**
   - Open a `.cfc` or `.cfm` file
   - Trigger completion with `Ctrl+Space`
   - Hover over functions
   - Use "Go to Definition" (F12)

### Neovim

1. **Configure LSP:**
```lua
local configs = require 'lspconfig.configs'
local lspconfig = require 'lspconfig'

configs.lucee_lsp = {
  default_config = {
    cmd = {'nc', 'localhost', '2089'},
    filetypes = {'cfml', 'cfm', 'cfc'},
    root_dir = lspconfig.util.root_pattern('.git'),
  },
}

lspconfig.lucee_lsp.setup{
  on_attach = function(client, bufnr)
    print('Lucee LSP attached')
  end
}
```

2. **Test:**
```vim
:LspInfo
:LspStart lucee_lsp
```

---

## Continuous Integration Testing

### GitHub Actions Example

```yaml
name: LSP Server Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2

      - name: Build Docker image
        run: docker build -f Dockerfile.lsp -t lucee-lsp:test .

      - name: Start LSP server
        run: |
          docker run -d \
            -p 2089:2089 \
            -e LUCEE_LSP_ENABLED=true \
            --name lucee-lsp \
            lucee-lsp:test

      - name: Wait for server
        run: |
          timeout 60 bash -c 'until nc -z localhost 2089; do sleep 1; done'

      - name: Run tests
        run: |
          python3 test-lsp-protocol.py

      - name: Check logs
        if: failure()
        run: docker logs lucee-lsp
```

---

## Advanced Testing

### Custom Test Cases

Create your own test cases by modifying `test-lsp-protocol.py`:

```python
def test_custom_feature(client):
    """Test a custom LSP feature"""
    request = {
        "jsonrpc": "2.0",
        "id": 99,
        "method": "workspace/symbol",
        "params": {
            "query": "myFunction"
        }
    }

    client.send_message(request)
    response = client.receive_message()

    # Add your assertions
    assert response is not None
    assert "result" in response

    return True
```

### Benchmarking

```bash
# Time 100 requests
time for i in {1..100}; do
  ./test-lsp-manual.sh > /dev/null 2>&1
done
```

---

## Test Checklist

Before considering the LSP server production-ready, verify:

- [ ] Server starts successfully
- [ ] Port is listening and accessible
- [ ] Initialize request returns capabilities
- [ ] Completion requests return items
- [ ] Hover requests return information
- [ ] Definition requests work
- [ ] References requests work
- [ ] Invalid methods return proper errors
- [ ] Shutdown/exit work correctly
- [ ] Multiple concurrent connections work
- [ ] Server handles malformed JSON gracefully
- [ ] Server logs errors appropriately
- [ ] Component loads from correct path
- [ ] Environment variables are respected
- [ ] Docker container restarts successfully
- [ ] IDE integration works

---

## Next Steps

After successful testing:

1. **Enhance LSPEndpoint.cfc** with real CFML parsing
2. **Add more LSP features** (symbols, formatting, diagnostics)
3. **Create VSCode extension** for easy IDE integration
4. **Add performance monitoring**
5. **Implement caching** for repeated requests
6. **Add authentication** if exposing publicly
7. **Write unit tests** for individual CFC methods
8. **Set up CI/CD** for automated testing

---

## Resources

- **LSP Specification:** https://microsoft.github.io/language-server-protocol/
- **Test Scripts:** `test-lsp-protocol.py`, `test-lsp-manual.sh`
- **Setup Guide:** `LSP_SETUP.md`
- **Validation Report:** `TEST_VALIDATION_REPORT.md`
