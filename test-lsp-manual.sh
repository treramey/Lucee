#!/bin/bash
# Manual LSP Testing Script - Interactive tests for Lucee LSP Server
# Usage: ./test-lsp-manual.sh [host] [port]

HOST="${1:-localhost}"
PORT="${2:-2089}"

echo "========================================================"
echo "Lucee LSP Server - Manual Test Suite"
echo "========================================================"
echo "Target: $HOST:$PORT"
echo ""

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counter
TESTS_PASSED=0
TESTS_FAILED=0

# Function to print test result
print_result() {
    if [ $1 -eq 0 ]; then
        echo -e "${GREEN}✓ PASSED${NC}"
        ((TESTS_PASSED++))
    else
        echo -e "${RED}✗ FAILED${NC}"
        ((TESTS_FAILED++))
    fi
}

# Test 1: Port connectivity
echo "Test 1: Checking if LSP server is reachable..."
if command -v nc &> /dev/null; then
    if nc -z -w 5 "$HOST" "$PORT" 2>/dev/null; then
        echo -e "  ${GREEN}✓${NC} Server is listening on $HOST:$PORT"
        print_result 0
    else
        echo -e "  ${RED}✗${NC} Cannot connect to $HOST:$PORT"
        echo ""
        echo "Server not running. Start it with:"
        echo "  docker-compose -f docker-compose.lsp.yml up -d"
        print_result 1
        exit 1
    fi
else
    echo -e "  ${YELLOW}⚠${NC} netcat (nc) not found, skipping connectivity test"
fi

echo ""

# Test 2: Send initialize request
echo "Test 2: Sending LSP initialize request..."

# Create initialize message
MESSAGE='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":null,"rootUri":"file:///tmp","capabilities":{}}}'
CONTENT_LENGTH=${#MESSAGE}

# Send request and capture response
RESPONSE=$(printf "Content-Length: %d\r\n\r\n%s" "$CONTENT_LENGTH" "$MESSAGE" | nc -w 5 "$HOST" "$PORT" 2>/dev/null)

if [ -n "$RESPONSE" ]; then
    echo -e "  ${GREEN}✓${NC} Received response from server"

    # Extract JSON from response (skip headers)
    JSON=$(echo "$RESPONSE" | sed -n '/^{/,$p' | head -1)

    if echo "$JSON" | grep -q '"result"'; then
        echo -e "  ${GREEN}✓${NC} Response contains result"

        # Check for capabilities
        if echo "$JSON" | grep -q '"capabilities"'; then
            echo -e "  ${GREEN}✓${NC} Response contains capabilities"

            # Pretty print some capabilities
            echo ""
            echo "  Server Capabilities:"
            echo "$JSON" | grep -o '"textDocumentSync":[0-9]*' | head -1 | sed 's/^/    - /'
            echo "$JSON" | grep -o '"hoverProvider":[a-z]*' | head -1 | sed 's/^/    - /'
            echo "$JSON" | grep -o '"completionProvider":{[^}]*}' | head -1 | sed 's/^/    - /'

            print_result 0
        else
            echo -e "  ${RED}✗${NC} Response missing capabilities"
            print_result 1
        fi
    elif echo "$JSON" | grep -q '"error"'; then
        echo -e "  ${RED}✗${NC} Server returned error: $JSON"
        print_result 1
    else
        echo -e "  ${RED}✗${NC} Invalid response format"
        print_result 1
    fi
else
    echo -e "  ${RED}✗${NC} No response received"
    print_result 1
fi

echo ""

# Test 3: Send completion request
echo "Test 3: Sending completion request..."

MESSAGE='{"jsonrpc":"2.0","id":2,"method":"textDocument/completion","params":{"textDocument":{"uri":"file:///tmp/test.cfc"},"position":{"line":0,"character":0}}}'
CONTENT_LENGTH=${#MESSAGE}

RESPONSE=$(printf "Content-Length: %d\r\n\r\n%s" "$CONTENT_LENGTH" "$MESSAGE" | nc -w 5 "$HOST" "$PORT" 2>/dev/null)

if [ -n "$RESPONSE" ]; then
    JSON=$(echo "$RESPONSE" | sed -n '/^{/,$p' | head -1)

    if echo "$JSON" | grep -q '"result"'; then
        echo -e "  ${GREEN}✓${NC} Received completion response"

        if echo "$JSON" | grep -q '"items"'; then
            echo -e "  ${GREEN}✓${NC} Response contains completion items"

            # Count items
            ITEM_COUNT=$(echo "$JSON" | grep -o '"label"' | wc -l)
            echo "  Found $ITEM_COUNT completion items"

            print_result 0
        else
            echo -e "  ${YELLOW}⚠${NC} No completion items in response"
            print_result 0
        fi
    else
        echo -e "  ${RED}✗${NC} Invalid completion response"
        print_result 1
    fi
else
    echo -e "  ${RED}✗${NC} No response received"
    print_result 1
fi

echo ""

# Test 4: Send hover request
echo "Test 4: Sending hover request..."

MESSAGE='{"jsonrpc":"2.0","id":3,"method":"textDocument/hover","params":{"textDocument":{"uri":"file:///tmp/test.cfc"},"position":{"line":0,"character":0}}}'
CONTENT_LENGTH=${#MESSAGE}

RESPONSE=$(printf "Content-Length: %d\r\n\r\n%s" "$CONTENT_LENGTH" "$MESSAGE" | nc -w 5 "$HOST" "$PORT" 2>/dev/null)

if [ -n "$RESPONSE" ]; then
    JSON=$(echo "$RESPONSE" | sed -n '/^{/,$p' | head -1)

    if echo "$JSON" | grep -q '"result"'; then
        echo -e "  ${GREEN}✓${NC} Received hover response"
        print_result 0
    else
        echo -e "  ${RED}✗${NC} Invalid hover response"
        print_result 1
    fi
else
    echo -e "  ${RED}✗${NC} No response received"
    print_result 1
fi

echo ""

# Test 5: Send invalid method (error handling)
echo "Test 5: Testing error handling (invalid method)..."

MESSAGE='{"jsonrpc":"2.0","id":4,"method":"textDocument/invalidMethod","params":{}}'
CONTENT_LENGTH=${#MESSAGE}

RESPONSE=$(printf "Content-Length: %d\r\n\r\n%s" "$CONTENT_LENGTH" "$MESSAGE" | nc -w 5 "$HOST" "$PORT" 2>/dev/null)

if [ -n "$RESPONSE" ]; then
    JSON=$(echo "$RESPONSE" | sed -n '/^{/,$p' | head -1)

    if echo "$JSON" | grep -q '"error"'; then
        echo -e "  ${GREEN}✓${NC} Server correctly returned error for invalid method"

        # Check error code
        if echo "$JSON" | grep -q '"-32601"'; then
            echo -e "  ${GREEN}✓${NC} Correct error code (-32601 Method not found)"
        fi

        print_result 0
    else
        echo -e "  ${YELLOW}⚠${NC} Expected error response for invalid method"
        print_result 0
    fi
else
    echo -e "  ${RED}✗${NC} No response received"
    print_result 1
fi

echo ""
echo "========================================================"
echo "TEST SUMMARY"
echo "========================================================"

TOTAL_TESTS=$((TESTS_PASSED + TESTS_FAILED))
echo "Passed: $TESTS_PASSED/$TOTAL_TESTS"
echo "Failed: $TESTS_FAILED/$TOTAL_TESTS"

if [ $TESTS_FAILED -eq 0 ]; then
    echo -e "\n${GREEN}🎉 ALL TESTS PASSED!${NC}"
    exit 0
else
    echo -e "\n${RED}⚠️  Some tests failed${NC}"
    exit 1
fi
