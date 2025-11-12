# Lucee LSP Server Setup Guide

This guide explains how to set up and use the Lucee Language Server Protocol (LSP) server in a Docker environment.

## Overview

The Lucee LSP server enables IDE features like:
- Code completion
- Hover information
- Go to definition
- Find references
- Syntax validation

## Architecture

```
┌─────────────────┐         ┌──────────────────┐
│   IDE/Editor    │ ◄─────► │  Lucee LSP       │
│  (VSCode, etc)  │  TCP    │  Server          │
│                 │  :2089  │  (Port 2089)     │
└─────────────────┘         └──────────────────┘
                                     │
                                     ▼
                            ┌──────────────────┐
                            │  LSPEndpoint.cfc │
                            │  (CFML Component)│
                            └──────────────────┘
```

## Files Created

1. **`core/src/main/cfml/context/org/lucee/cfml/lsp/LSPEndpoint.cfc`**
   - The CFML component that handles LSP messages
   - Implements LSP protocol methods (initialize, completion, hover, etc.)

2. **`core/src/main/java/lucee/runtime/config/ConfigServerImpl.java`** (modified)
   - Initializes LSPEndpointFactory during server startup

3. **`Dockerfile.lsp`**
   - Docker image configuration for running Lucee with LSP

4. **`docker-compose.lsp.yml`**
   - Docker Compose configuration for easy deployment

## Configuration via Environment Variables

The LSP server is configured using these environment variables:

| Variable | Default | Description |
|----------|---------|-------------|
| `LUCEE_LSP_ENABLED` | `false` | Set to `true` to enable the LSP server |
| `LUCEE_LSP_PORT` | `2089` | TCP port for the LSP server to listen on |
| `LUCEE_LSP_COMPONENT` | `org.lucee.cfml.lsp.LSPEndpoint` | Path to the CFC that handles LSP messages |
| `LUCEE_LSP_STATELESS` | `false` | If `true`, creates a new component instance for each request |

## Quick Start with Docker

### 1. Build and Run with Docker Compose

```bash
# Build the image
docker-compose -f docker-compose.lsp.yml build

# Start the container
docker-compose -f docker-compose.lsp.yml up -d

# View logs
docker-compose -f docker-compose.lsp.yml logs -f
```

### 2. Build and Run with Docker directly

```bash
# Build the image
docker build -f Dockerfile.lsp -t lucee-lsp:latest .

# Run the container
docker run -d \
  -p 8080:8080 \
  -p 2089:2089 \
  -e LUCEE_LSP_ENABLED=true \
  -e LUCEE_LSP_PORT=2089 \
  --name lucee-lsp \
  lucee-lsp:latest
```

### 3. Verify LSP Server is Running

```bash
# Check if the port is listening
nc -zv localhost 2089

# Or use telnet
telnet localhost 2089

# Check Lucee logs for LSP initialization
docker logs lucee-lsp | grep -i lsp
```

You should see logs like:
```
- LSPEndpointFactory Starting
- LSPEndpointFactory Initialized
INFO: LSP server port: 2089
INFO: LSP server component endpoint: org.lucee.cfml.lsp.LSPEndpoint
INFO: LSP server started
```

## Connecting an IDE/Editor

### Visual Studio Code (with a custom extension)

1. Install a generic LSP client extension or create your own
2. Configure it to connect to `localhost:2089`
3. Example settings.json:

```json
{
  "lucee-lsp.server": {
    "host": "localhost",
    "port": 2089
  }
}
```

### Neovim with nvim-lspconfig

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

lspconfig.lucee_lsp.setup{}
```

## Testing the LSP Server Manually

You can test the LSP server using netcat:

```bash
# Connect to the LSP server
nc localhost 2089

# Send an initialize request (paste this as one line):
Content-Length: 118

{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":null,"rootUri":"file:///tmp","capabilities":{}}}
```

Expected response:
```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "result": {
    "capabilities": {
      "textDocumentSync": 1,
      "completionProvider": {
        "resolveProvider": false,
        "triggerCharacters": [".", "#"]
      },
      "hoverProvider": true,
      "definitionProvider": true,
      "referencesProvider": true
    },
    "serverInfo": {
      "name": "Lucee LSP Server",
      "version": "0.1.0"
    }
  }
}
```

## Customizing the LSP Endpoint

You can create your own custom LSP endpoint component:

1. Create a new CFC at any location accessible to Lucee:

```cfml
// /path/to/MyCustomLSPEndpoint.cfc
component {
    public any function execute(required struct message, required any factory) {
        // Your custom LSP logic here
        return {
            "jsonrpc": "2.0",
            "id": message.id,
            "result": {/* your response */}
        };
    }
}
```

2. Set the environment variable to point to your component:

```bash
LUCEE_LSP_COMPONENT=path.to.MyCustomLSPEndpoint
```

## Advanced Configuration

### Custom Port

```yaml
# docker-compose.lsp.yml
environment:
  - LUCEE_LSP_ENABLED=true
  - LUCEE_LSP_PORT=9999  # Custom port
ports:
  - "9999:9999"
```

### Stateless Mode

For debugging or development, enable stateless mode to create a new component instance for each request:

```bash
LUCEE_LSP_STATELESS=true
```

### Running Without Docker

If running Lucee directly (not in Docker):

1. Set the environment variables before starting Lucee:

```bash
export LUCEE_LSP_ENABLED=true
export LUCEE_LSP_PORT=2089
export LUCEE_LSP_COMPONENT=org.lucee.cfml.lsp.LSPEndpoint

# Start Lucee/Tomcat
./catalina.sh run
```

2. Or set them as Java system properties:

```bash
java -Dlucee.lsp.enabled=true \
     -Dlucee.lsp.port=2089 \
     -Dlucee.lsp.component=org.lucee.cfml.lsp.LSPEndpoint \
     -jar lucee.jar
```

## Troubleshooting

### LSP Server Not Starting

1. Check if LSP is enabled:
   ```bash
   docker exec lucee-lsp env | grep LUCEE_LSP
   ```

2. Check Lucee logs:
   ```bash
   docker logs lucee-lsp 2>&1 | grep -i lsp
   ```

3. Verify the component exists:
   ```bash
   docker exec lucee-lsp ls -la /usr/local/tomcat/webapps/ROOT/WEB-INF/lucee/context/org/lucee/cfml/lsp/
   ```

### Port Already in Use

Change the port in both places:
```yaml
environment:
  - LUCEE_LSP_PORT=9999
ports:
  - "9999:9999"
```

### Component Not Found

Ensure the CFC is in the correct location:
- `/WEB-INF/lucee/context/org/lucee/cfml/lsp/LSPEndpoint.cfc` (web context)
- Or in your application's component path

## Next Steps

1. **Enhance the LSPEndpoint.cfc** with real CFML parsing and analysis
2. **Create a VSCode extension** that connects to this LSP server
3. **Add more LSP features**:
   - Document symbols
   - Code formatting
   - Diagnostics (errors/warnings)
   - Code actions (quick fixes)
   - Rename support

## References

- LSP Specification: https://microsoft.github.io/language-server-protocol/
- Lucee Documentation: https://docs.lucee.org/
- LSPEndpointFactory source: `core/src/main/java/lucee/runtime/lsp/LSPEndpointFactory.java`
