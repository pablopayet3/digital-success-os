"""One customer's whole conversation, as every team sees it. Synthetic data, fictional company.

The agent's conversation, then each reply a person sent and each task closed in the CRM,
in order. Every task of the customer shows the same thread, read from the shared store
each time the page is drawn, so a reply sent by one team is visible to the other at once.
At a real company the two tools copy this to each other through a connector (ADR 0037).
"""

from __future__ import annotations

import json

from common.config import load_yaml

QUEUE_NAMES = {key: queue["name"] for key, queue in load_yaml("routing.yaml")["queues"].items()}
REPLY_MARK = "Reply sent to the customer:"


def account_thread(store, account_id: str, since: str) -> list[dict]:
    """[{"who", "text", "day"}], oldest first, for the customer's latest conversation on or
    before `since` and everything people did after it."""
    conversation = store.one(
        "SELECT day, transcript FROM conversations WHERE account_id = :account AND day <= :since "
        "ORDER BY day DESC, conversation_id DESC LIMIT 1",
        account=account_id,
        since=since,
    )
    thread = []
    start = since
    if conversation:
        start = conversation["day"]
        for turn in json.loads(conversation["transcript"]):
            who = "The customer" if turn["role"] == "customer" else "The AI agent"
            thread.append({"who": who, "text": turn["text"], "day": conversation["day"]})
    tasks = store.rows(
        "SELECT cta_id, queue, resolved_on, resolved_by, outcome_notes FROM ctas "
        "WHERE account_id = :account AND status = 'resolved' AND resolved_on >= :start "
        "ORDER BY resolved_on, cta_id",
        account=account_id,
        start=start,
    )
    for task in tasks:
        team = QUEUE_NAMES.get(task["queue"], task["queue"])
        notes = task["outcome_notes"] or ""
        if REPLY_MARK in notes:
            reply = notes.split(REPLY_MARK, 1)[1].strip()
            thread.append({"who": f"{team} (a person)", "text": reply, "day": task["resolved_on"]})
        elif task["resolved_by"] == "salesforce":
            text = f"Task {task['cta_id']} was completed in Salesforce."
            thread.append({"who": f"{team} (a person)", "text": text, "day": task["resolved_on"]})
    return thread
