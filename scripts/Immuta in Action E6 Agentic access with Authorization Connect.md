# Immuta in Action, Episode 6: Agentic Access with Authorization Connect

**The question:** What happens when an AI agent asks for data?\
**Platform:** Snowflake, through an MCP client (Claude is used below; ChatGPT, Cursor, Glean or Dust work the same way)\
**Runtime:** \~7 minutes\
**Cast:** Priya (central governance), Alex and Jordan (analysts), Marcus (domain steward), plus a new identity: the **Meridian Analyst Assistant** agent

> [!IMPORTANT]
> Authorization Connect is in **private preview** and the Immuta MCP server is in **public preview**. Confirm both are enabled on the demo tenant, and re-check every label in this script against the current docs before recording.

## Pre-production checklist

**Identities**

- [ ] Agent **Meridian Analyst Assistant** registered in Immuta, in group `Agents`
- [ ] The agent has a Snowflake PAT
- [ ] Alex and Jordan have **no** Snowflake accounts of their own (or hide them; the point is they don't need them)
- [ ] Jordan is **not** in `fraud-analysts` and has no access to Fraud Signals

**Policies (carried over from earlier episodes)**

- [ ] E1: birthright access and guardrail on card tables
- [ ] E2: country row-level filter (Alex = US, Jordan = JP)
- [ ] E3: PII masking (emails hashed)
- [ ] E4: review flow on the Fraud Signals data product (non-fraud-analysts go to Marcus)
- [ ] Grant policy giving group `Agents` access to the reference table `MERIDIAN.REF.MERCHANT_CATEGORIES` (set up by Terraform from the start). Alex and Jordan do **not** have access to it.

**Authorization Connect**

- [ ] Agent portal `card-payments` (endpoint `https://<tenant>/mcp/card-payments`)
- [ ] Snowflake MCP server, access model **On behalf of each user**, only the SQL execution tool allowed, slug `snowflake`
- [ ] Immuta MCP server, slug `immuta`
- [ ] Meridian Analyst Assistant attached to the portal

**Screens**

- [ ] Claude logged in as Alex, and separately as Jordan (two browser profiles)
- [ ] Claude logged in as Marcus with the Immuta MCP server connected
- [ ] Snowflake query history open as an admin

## Script

### Scene 1: Cold open (0:00 to 0:25)

**On screen:** Series title card.

**Voiceover:**

> "Welcome to Immuta in Action. Across five episodes, Meridian Bank has governed who gets in, which rows and values they see, how exceptions are handled, and every app beyond the data platform. But Meridian's analysts don't only write SQL any more. They ask AI agents. In this final episode we're answering the question: what happens when an AI agent asks for data?"

### Scene 2: The problem (0:25 to 1:15)

**On screen:** Simple two-panel diagram. Left: "Shared service account" with every user funnelled into one identity. Right: "User's own credentials" with the agent holding a user's full key ring.

**Voiceover:**

> "Most teams connect agents to data in one of two ways, and both are bad.
>
> Option one: give the agent a shared service account. Now everyone who talks to the agent gets the same broad access, the policies we built in this series stop applying, and the audit log shows a single robot doing everything.
>
> Option two: let the agent use the user's own credentials. Now the agent inherits everything the user can do, every user needs a data platform account, and you can't tell the human from the agent in the logs.
>
> Meridian wants a third option: the agent gets exactly what the user is allowed, for this conversation only, and is recorded as itself."

### Scene 3: Set up the agent portal (1:15 to 2:20)

**On screen:** Log in to Authorization Connect as **Priya**.

1. Show the registered agent **Meridian Analyst Assistant**, and its group `Agents`.
2. Open the agent portal `card-payments`.
3. Show the two MCP servers: `snowflake` with access model **On behalf of each user**, and `immuta`.
4. Show the allowed tools list: only the SQL tool from Snowflake, plus the Immuta discovery and request tools. Point out the slug prefixes, such as `snowflake_execute_sql` and `immuta_submit_access_request`.

**Voiceover:**

> "Priya sets this up once in Authorization Connect. First, the agent is a real identity in Immuta, with its own groups and policies. It's not pretending to be anyone.
>
> Then she creates an agent portal for the Card Payments team. It bundles the tools the agent can use: Snowflake, set to act on behalf of each user, and the Immuta MCP server, so the agent can find data and request access.
>
> She picks exactly which tools are exposed. Fewer, relevant tools make for a safer, better agent."

### Scene 4: Connect the AI assistant (2:20 to 2:50)

**On screen:** As **Alex** in Claude, add a custom connector with the portal URL. Sign in through Meridian's identity provider. The Snowflake and Immuta tools appear.

**Voiceover:**

> "Alex adds the portal to her AI assistant like any other MCP server, and signs in once with her normal company login. She doesn't have a Snowflake account. She doesn't need one."

### Scene 5: Same question, two users (2:50 to 4:10)

**On screen:** As Alex, type:

```text
What were our top 5 merchant categories by spend last month? Include the customer email of the biggest spender in each.
```

Show the agent calling `snowflake_execute_sql`. The answer shows **US transactions only**, with **hashed emails**, and merchant category names from the reference table.

Switch to **Jordan** and ask the same question. The answer shows **Japanese transactions only**.

Switch to Snowflake query history. Show the queries ran under short-lived `IMMUTA_VENDED_...` roles, not a shared service account.

**Voiceover:**

> "Alex asks a plain-English question. Behind the scenes, Immuta creates a short-lived session role for Alex and this agent, and the query runs in Snowflake under that role.
>
> Look at the answer. US transactions only, from Episode 2. Emails hashed, from Episode 3. Every policy we've built applies to the agent automatically, because the agent is working on Alex's behalf.
>
> Jordan asks the identical question and gets Japan only. Same agent, same question, different answers, because they're different people.
>
> Notice the merchant category names. That reference table is something neither Alex nor Jordan can query directly, but the agent can. Immuta combines the agent's access with the user's for the session, so the agent can do its job without opening that table to every human.
>
> And in Snowflake, each query ran under its own temporary role, not a shared service account. The audit trail shows both the human who asked and the agent that acted."

### Scene 6: Step up access in the conversation (4:10 to 5:30)

**On screen:** As **Jordan**, type:

```text
Are any of our top Tokyo merchants showing up in the fraud signals data?
```

1. The Snowflake query fails: not authorized.
2. The agent calls the Immuta discovery tools and finds the **Fraud Signals** data product.
3. The agent calls `immuta_get_access_request_forms`, shows the data use agreement, and asks Jordan what the data is for.
4. Jordan replies: `Fraud detection on Tokyo merchants. I agree to the data use agreement.`
5. The agent calls `immuta_submit_access_request` and reports the request is pending review.

**Voiceover:**

> "Now Jordan asks about fraud signals, which she doesn't have access to. In the old world, that's a dead end and a ticket.
>
> Here, the agent finds the right data product through Immuta, shows Jordan the data use agreement, asks why she needs it, and submits the request for her, without leaving the conversation.
>
> The agent can't bypass anything. It goes through the same request form, the same data use agreement and the same review flow as everyone else."

### Scene 7: The reviewer approves from his own assistant (5:30 to 6:15)

**On screen:** As **Marcus** in Claude, type:

```text
Show me pending access requests for the Fraud Signals data product.
```

The agent calls `immuta_search_access_requests` and lists Jordan's request with her purpose and attributes. Marcus types:

```text
Approve Jordan's request for 7 days.
```

The agent calls `immuta_review_access_request`.

**Voiceover:**

> "Jordan isn't a fraud analyst, so the review flow from Episode 4 sends her request to Marcus. Marcus lives in his AI assistant too. He asks what's waiting, sees Jordan's context, and approves it for a week. He can only approve requests he's authorized to review."

### Scene 8: Back to the answer (6:15 to 6:45)

**On screen:** As **Jordan**, type:

```text
Has my request been approved? If so, answer my question.
```

The agent checks the request with `immuta_get_access_request`, re-runs the Snowflake query and answers with the matching merchants.

**Voiceover:**

> "Jordan checks in. Approved. The agent runs the query again and answers the original question. One conversation, from question to governed answer, with nobody granting access by hand."

### Scene 9: Series recap and outro (6:45 to 7:30)

**On screen:** Series recap card listing all six episodes.

**Voiceover:**

> "That's the series. At Meridian Bank:
>
> - **Who gets in** is decided by birthright policies inside domain guardrails.
> - **Which rows and which values** are decided by row-level and masking policies.
> - **Exceptions** go through the Request app and dynamic review flows.
> - **Dashboards and apps** are governed through custom securables.
> - **AI agents** get exactly what the user is allowed, for the conversation only, through Authorization Connect.
>
> One set of policies, written once, enforced for people and agents alike. Thanks for watching Immuta in Action."

## Optional extensions (for a longer cut)

- **Masking exception by agent:** Alex asks for the unhashed emails. The agent lists the columns and submits a masking exception instead of an access request.
- **Second portal:** show a separate `data-science` portal with different tools, to make the point that you create one portal per team or purpose.
- **Bring your own gateway:** mention that Authorization Connect can sit in front of or behind an existing agent gateway.

## Objection handling

| Objection | Response |
| --- | --- |
| "We already connect our agents with a service account." | "Then every user of that agent has the service account's access, and your logs can't tell users apart. Authorization Connect scopes each session to the actual user and records the agent as itself." |
| "Do our business users need Snowflake accounts?" | "No. They sign in once through your identity provider. The agent connects as itself, scoped to a short-lived role that represents the user's access." |
| "Does Immuta rewrite the agent's SQL?" | "No. Authorization Connect doesn't rewrite queries or filter results. The query runs in your data platform, and native controls driven by Immuta policies decide what comes back." |
| "Which AI tools work with it?" | "Any MCP client, such as Claude, ChatGPT, Cursor, Glean and Dust. You keep your existing agent setup." |
| "Can an agent approve its own requests?" | "No. The Immuta MCP server can't bypass request forms or data use agreements, and can only approve requests the signed-in user is authorized to review." |
| "Is it generally available?" | "Authorization Connect is in private preview today. Your Immuta team can enable it for your account." |

## Reset steps

1. Revoke Jordan's access to Fraud Signals.
2. Disconnect the connectors in each Claude profile if you want to re-record the sign-in.

## Claims to verify before publishing

- Current Authorization Connect console labels (agent portals, MCP servers, access models, allowed tools)
- Exact tool names exposed by the Snowflake MCP server in your portal
- Exact names of the Immuta discovery tools (the request and review tool names above are from the docs)
- How long the session role lasts, and what happens to stepped-up access when the conversation ends
- Whether review flows can take the attached agent into account yet (documented as "coming soon")

## Sources

- [Authorization Connect (Immuta SaaS docs)](https://documentation.immuta.com/saas/agentic-access/authorization-connect)
- [Authorization Connect Reference Guide (Immuta SaaS docs)](https://documentation.immuta.com/saas/agentic-access/authorization-connect/authorization-connect-reference-guide)
- [Agentic Data Access Reference Guide (Immuta SaaS docs)](https://documentation.immuta.com/saas/agentic-access/introduction-1/agentic-data-access-reference-guide)
- [Immuta MCP Server (Immuta SaaS docs)](https://documentation.immuta.com/saas/developer-guides/immuta-mcp-server)
