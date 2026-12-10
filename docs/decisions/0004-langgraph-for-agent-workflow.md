# 0004. LangGraph for the agent workflow

- Date: 2025-10-24 (first commit `c6a5c0a` already has the agent)
- Status: accepted (2026-12-04)

## Context

- The agent runs a loop: load memory, score it, choose to explore or exploit, then move.
- The author wanted **control**: a workflow with fixed steps and clear branches, not a free LLM agent.
- The author already knew state machines. LangGraph was the one agent framework they had tried, in the [Hugging Face Agents Course](https://huggingface.co/learn/agents-course/unit2/langgraph/introduction).
- The agent had to work first. Agentic AI (an LLM that plans) is part of the learning path, but it needs the infrastructure to run first.

## Decision

Build the agent workflow as a [LangGraph](https://github.com/langchain-ai/langgraph) `StateGraph` (`Agent._build()` in `app/agent/src/agent.py`).

Why:

- **Controlled.** Each step is a node, and each branch is an explicit edge. The flow is easy to follow and to test.
- **Controlled randomness.** The agent uses no LLM. It follows fixed rules. Randomness exists only in two known places: `random.choice` when exploring, and `random.random()` when choosing between explore and exploit. Two runs can take different paths, but the author knows where and why.
- **More than a plain state machine.** LangGraph handles the shared state and the conditional edges, and stays simple as the workflow grows ([When to use LangGraph](https://huggingface.co/learn/agents-course/en/unit2/langgraph/when_to_use_langgraph)).
- **Ready for LLM steps.** LangGraph is built for LLM agents, so an LLM node can be added later without changing frameworks.

## Consequences

Easier:

- The workflow is visible in one place (`Agent._build()`).
- An LLM step (for example, to read the goal or to plan) can be added as a new node.

Harder, or still to do:

- LangGraph is a heavy dependency for a small graph.
- Another framework may replace it if one fits better, or if LangGraph becomes a bottleneck. That would be a new decision.

## Sources

- LangGraph: <https://github.com/langchain-ai/langgraph>
- Hugging Face Agents Course, LangGraph unit: <https://huggingface.co/learn/agents-course/unit2/langgraph/introduction>
- When to use LangGraph: <https://huggingface.co/learn/agents-course/en/unit2/langgraph/when_to_use_langgraph>
- Code: `app/agent/src/agent.py`
