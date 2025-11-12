# LSP Testing Quick Reference

## Quick Start (30 seconds)

```bash
# 1. Start server
docker-compose -f docker-compose.lsp.yml up -d

# 2. Run tests
./test-lsp-protocol.py

# 3. Done!
```

## Common Commands

```bash
# Start LSP server
docker-compose -f docker-compose.lsp.yml up -d

# Stop LSP server
docker-compose -f docker-compose.lsp.yml down

# View logs
docker-compose -f docker-compose.lsp.yml logs -f

# Restart server
docker-compose -f docker-compose.lsp.yml restart

# Check if running
docker-compose -f docker-compose.lsp.yml ps

# Check if port is open
nc -zv localhost 2089
```

## Test Scripts

| Script | Purpose | Usage |
|--------|---------|-------|
| `test-lsp-protocol.py` | Full Python test suite | `./test-lsp-protocol.py` |
| `test-lsp-manual.sh` | Bash-based tests | `./test-lsp-manual.sh` |
| `test-lsp.sh` | Simple connectivity test | `./test-lsp.sh` |

## Manual Testing

```bash
# Connect and send initialize
echo 'Content-Length: 118

{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":null,"rootUri":"file:///tmp","capabilities":{}}}' | nc localhost 2089
```

## Troubleshooting

| Problem | Solution |
|---------|----------|
| Can't connect | `docker-compose -f docker-compose.lsp.yml up -d` |
| No response | Check logs: `docker logs lucee-lsp \| grep -i lsp` |
| Port in use | Change port in `docker-compose.lsp.yml` |
| Build fails | Check Maven/Java version |

## Expected Log Messages

```
- LSPEndpointFactory Starting
- LSPEndpointFactory Initialized
- LSP server port: 2089
- LSP server started
```

## Environment Variables

```bash
LUCEE_LSP_ENABLED=true
LUCEE_LSP_PORT=2089
LUCEE_LSP_COMPONENT=org.lucee.cfml.lsp.LSPEndpoint
LUCEE_LSP_STATELESS=false
```

## Test Checklist

- [ ] Port 2089 is listening
- [ ] Initialize request succeeds
- [ ] Completion returns items
- [ ] Hover returns info
- [ ] Invalid methods return errors
- [ ] Logs show "LSP server started"

## More Info

- Full guide: `TESTING_GUIDE.md`
- Setup: `LSP_SETUP.md`
- Validation: `TEST_VALIDATION_REPORT.md`
