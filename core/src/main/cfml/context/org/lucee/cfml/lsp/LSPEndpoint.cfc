/**
 * Default LSP Endpoint Component
 * This component processes Language Server Protocol messages for Lucee
 */
component {

	/**
	 * Process incoming LSP message
	 * @param message The deserialized JSON-RPC message
	 * @param factory The LSPEndpointFactory instance for sending messages back
	 * @return struct or string The response to send back to the client
	 */
	public any function execute(required struct message, required any factory) {

		// Log the incoming message for debugging
		if (structKeyExists(message, "method")) {
			var method = message.method;

			// Handle LSP lifecycle methods
			if (method == "initialize") {
				return handleInitialize(message, factory);
			}
			else if (method == "initialized") {
				return handleInitialized(message, factory);
			}
			else if (method == "shutdown") {
				return handleShutdown(message, factory);
			}
			else if (method == "exit") {
				return handleExit(message, factory);
			}
			// Handle document synchronization
			else if (method == "textDocument/didOpen") {
				return handleDidOpen(message, factory);
			}
			else if (method == "textDocument/didChange") {
				return handleDidChange(message, factory);
			}
			else if (method == "textDocument/didClose") {
				return handleDidClose(message, factory);
			}
			// Handle language features
			else if (method == "textDocument/completion") {
				return handleCompletion(message, factory);
			}
			else if (method == "textDocument/hover") {
				return handleHover(message, factory);
			}
			else if (method == "textDocument/definition") {
				return handleDefinition(message, factory);
			}
			else if (method == "textDocument/references") {
				return handleReferences(message, factory);
			}
			// Default handler for unknown methods
			else {
				return handleUnknownMethod(message, factory);
			}
		}

		// If no method specified, return error
		return {
			"jsonrpc": "2.0",
			"id": message.id ?: javacast("null", ""),
			"error": {
				"code": -32600,
				"message": "Invalid Request - no method specified"
			}
		};
	}

	private function handleInitialize(required struct message, required any factory) {
		return {
			"jsonrpc": "2.0",
			"id": message.id,
			"result": {
				"capabilities": {
					"textDocumentSync": 1, // Full document sync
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
		};
	}

	private function handleInitialized(required struct message, required any factory) {
		// Notification - no response needed
		return javacast("null", "");
	}

	private function handleShutdown(required struct message, required any factory) {
		return {
			"jsonrpc": "2.0",
			"id": message.id,
			"result": javacast("null", "")
		};
	}

	private function handleExit(required struct message, required any factory) {
		// Notification - no response needed
		return javacast("null", "");
	}

	private function handleDidOpen(required struct message, required any factory) {
		// Notification - no response needed
		// You can store the document content here
		return javacast("null", "");
	}

	private function handleDidChange(required struct message, required any factory) {
		// Notification - no response needed
		// You can update the document content here
		return javacast("null", "");
	}

	private function handleDidClose(required struct message, required any factory) {
		// Notification - no response needed
		return javacast("null", "");
	}

	private function handleCompletion(required struct message, required any factory) {
		// Return basic CFML completions
		return {
			"jsonrpc": "2.0",
			"id": message.id,
			"result": {
				"isIncomplete": false,
				"items": [
					{
						"label": "writeOutput",
						"kind": 3, // Function
						"detail": "writeOutput(string output)",
						"documentation": "Writes output to the response stream"
					},
					{
						"label": "writeDump",
						"kind": 3, // Function
						"detail": "writeDump(any var)",
						"documentation": "Dumps a variable for debugging"
					}
				]
			}
		};
	}

	private function handleHover(required struct message, required any factory) {
		return {
			"jsonrpc": "2.0",
			"id": message.id,
			"result": {
				"contents": {
					"kind": "markdown",
					"value": "Lucee CFML Language Server\n\nHover information will be provided here."
				}
			}
		};
	}

	private function handleDefinition(required struct message, required any factory) {
		return {
			"jsonrpc": "2.0",
			"id": message.id,
			"result": []
		};
	}

	private function handleReferences(required struct message, required any factory) {
		return {
			"jsonrpc": "2.0",
			"id": message.id,
			"result": []
		};
	}

	private function handleUnknownMethod(required struct message, required any factory) {
		// Return method not found error
		return {
			"jsonrpc": "2.0",
			"id": message.id ?: javacast("null", ""),
			"error": {
				"code": -32601,
				"message": "Method not found: " & message.method
			}
		};
	}
}
