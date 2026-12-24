"""Optional Codex app-server transport for the historical single-tool lab protocol."""
import json
import subprocess


class Agent:
    def __init__(self, neutral, model, effort):
        self.effort = effort
        self.server = subprocess.Popen(
            ["codex", "app-server", "--stdio", "--disable", "apps", "--disable", "plugins",
             "-c", 'web_search="disabled"', "--log-dir", str(neutral / "logs")],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
            text=True, cwd=neutral)
        try:
            self.call("initialize", clientInfo=dict(name="field_test", version="1.0"),
                      capabilities=dict(experimentalApi=True))
            self.send(method="initialized")
            tool = dict(type="function", name="lab", description=(
                "Run bash in private offline /work. Files persist. Use Rscript --vanilla for R. "
                "Read-only official docs at /docs including case-studies.md, package READMEs, "
                "help, examples and vignettes. Each command starts a new process."),
                inputSchema=dict(type="object", properties={"command": {"type": "string"}},
                                 required=["command"], additionalProperties=False))
            thread = self.call(
                "thread/start", cwd=str(neutral), model=model, ephemeral=True,
                approvalPolicy="never", isolatedDynamicTools=True,
                baseInstructions="Work independently using only the supplied offline lab.",
                developerInstructions="Save deliverables in /work. No outside resources, source "
                                      "code inspection or other agents.",
                dynamicTools=[tool], environments=[],
                config={"web_search": "disabled", "model_reasoning_effort": effort})
            expected = dict(model=model, reasoningEffort=effort, approvalPolicy="never",
                            instructionSources=[], isolatedDynamicTools=True)
            if any(thread.get(k) != v for k, v in expected.items()):
                raise RuntimeError("Unverified model, effort or isolation settings")
            self.thread = thread["thread"]["id"]
        except BaseException:
            self.close()
            raise

    def send(self, **data):
        self.server.stdin.write(json.dumps(dict(jsonrpc="2.0", **data)) + "\n")
        self.server.stdin.flush()

    def receive(self):
        line = self.server.stdout.readline()
        if not line:
            raise RuntimeError("App server stopped")
        return json.loads(line)

    def call(self, method, **params):
        self.send(method=method, params=params, id=10)
        while True:
            event = self.receive()
            if "id" in event and "method" in event:
                raise RuntimeError("Unexpected server request")
            if event.get("id") == 10:
                if "error" in event:
                    raise RuntimeError("Server rejected " + method)
                return event["result"]

    def turn(self, prompt, execute):
        self.call("turn/start", threadId=self.thread, input=[dict(type="text", text=prompt)],
                  effort=self.effort)
        answer = ""
        while True:
            event = self.receive()
            method, data = event.get("method"), event.get("params", {})
            if method == "item/tool/call":
                if data["threadId"] != self.thread or data["tool"] != "lab":
                    raise RuntimeError("Unexpected tool")
                result = execute(data["arguments"]["command"])
                self.send(id=event["id"], result=dict(success=True, contentItems=[
                    dict(type="inputText", text=result)]))
            elif method == "item/completed" and data["item"]["type"] == "agentMessage":
                answer = data["item"]["text"]
            elif method == "turn/completed":
                if data["turn"]["status"] != "completed" or not answer.strip():
                    raise RuntimeError("Incomplete turn")
                return answer
            elif method and "id" in event:
                raise RuntimeError("Unexpected server request")

    def close(self):
        self.server.stdin.close()
        try:
            self.server.wait(5)
        except subprocess.TimeoutExpired:
            self.server.kill()
            self.server.wait()
        self.server.stdout.close()
