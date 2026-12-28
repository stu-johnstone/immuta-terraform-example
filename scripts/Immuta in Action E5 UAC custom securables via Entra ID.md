# Immuta in Action, Episode 5: UAC Custom Securables via Microsoft Entra ID

**The question:** What about everything that isn't a table?\
**Platforms:** Microsoft Entra ID and Power BI (any app that can grant access by Entra group works)\
**Runtime:** \~5 minutes\
**Cast:** Priya (central governance), Sam (fraud data scientist)

## Pre-production checklist

- [ ] Entra security group `immuta-uac-fraud-dashboard` created, **empty**, and used only for this purpose
- [ ] Power BI report **Card Fraud Command Center** shared only with that group
- [ ] Immuta system account in Entra has `GroupMember.ReadWrite.All`, `Group.Read.All` and `User.Read.All`
- [ ] Sam is registered in Immuta, is in group `fraud-analysts`, and has `Training = Data Privacy`
- [ ] Sam has access to the Fraud Signals data product (approved in E4; if recording this episode on its own, have Sam request it off camera)
- [ ] Sam is **not** a member of the Entra group yet
- [ ] Browser tabs: Immuta (Priya), Entra admin center on the group's **Members** page, Power BI as Sam

## Script

### Scene 1: Cold open (0:00 to 0:20)

**On screen:** Series title card.

**Voiceover:**

> "Welcome to Immuta in Action. Over four episodes we've governed tables in Snowflake. In this episode we're answering the question: what about everything that isn't a table?"

### Scene 2: The problem (0:20 to 1:00)

**On screen:** As Sam, open the Power BI link. Access denied.

**Voiceover:**

> "Sam now has the fraud data, but the fraud team lives in a Power BI dashboard built on top of it. Access to that dashboard is managed somewhere else entirely: a group in Entra ID, updated by hand, by whoever gets the ticket.
>
> So Meridian has well-governed tables, and a side door with none of the same rules. Dashboards, apps, APIs and file shares all have the same problem."

### Scene 3: Connect Entra ID (1:00 to 1:40)

**On screen:** Log in as **Priya**.

1. Register **Microsoft Entra ID** as an identity platform connection.
2. Set the access group prefix to `immuta-uac-`.
3. Show that Immuta has registered `immuta-uac-fraud-dashboard`, and no other groups.

**Voiceover:**

> "Priya connects Meridian's Entra directory to Immuta. She gives Immuta a prefix, so it only picks up groups that start with immuta-uac. Immuta doesn't create, rename or delete groups. It only manages which Immuta users are in them."

### Scene 4: Register the dashboard as a custom securable (1:40 to 2:30)

**On screen:**

1. Register a custom connection named `Power BI`, with the Power BI logo.
2. Add a folder `Fraud` and a custom securable `Card Fraud Command Center`.
3. Declare the access group `immuta-uac-fraud-dashboard` on the securable.
4. Tag the securable `Sensitivity.Confidential`.

**Voiceover:**

> "Next, she registers the dashboard itself as a custom securable. Immuta doesn't need to integrate with Power BI. It just needs to know that the dashboard exists, and that membership of this Entra group is what opens it.
>
> And because it's tagged confidential, the guardrail from Episode 1 applies here too. No privacy training, no dashboard."

### Scene 5: One policy, enforced through Entra (2:30 to 3:40)

**On screen:**

1. **Policies &gt; Subscription Policies &gt; Add Subscription Policy**
2. Name: `Fraud dashboard access`
3. **Allow users to subscribe when user is a member of group** `fraud-analysts`
4. Where: the `Card Fraud Command Center` securable
5. Activate.
6. Switch to the Entra admin center and refresh the group's Members page. **Sam appears.**
7. Switch to Power BI as Sam and reload. **The dashboard opens.**

**Voiceover:**

> "Now it's the same kind of policy you've seen all series: fraud analysts get the fraud dashboard.
>
> Watch the Entra group. Immuta decided Sam qualifies, so it added Sam to the group. Sam reloads Power BI, and the dashboard opens.
>
> Immuta made the decision. Entra and Power BI enforced it. The access rule lives in the same place as every other rule at Meridian."

### Scene 6: Access that follows the person (3:40 to 4:20)

**On screen:** Remove Sam from `fraud-analysts`. Refresh the Entra group: Sam is gone. Reload Power BI as Sam: access denied. Add Sam back (off camera).

**Voiceover:**

> "When Sam moves off the fraud team, the policy no longer applies, Immuta removes Sam from the Entra group, and the dashboard closes. No ticket, and no forgotten access sitting in a group nobody reviews."

### Scene 7: Recap and outro (4:20 to 5:10)

**On screen:** Recap card listing the five episodes so far.

**Voiceover:**

> "That's five episodes. At Meridian Bank:
>
> - **Who gets in** is decided by birthright policies inside domain guardrails.
> - **Which rows and which values** are decided by row-level and masking policies.
> - **Exceptions** go through the Request app and dynamic review flows.
> - **Everything else**, from dashboards to apps to APIs, is governed by the same policies through custom securables.
>
> One set of policies, written once, enforced everywhere. But Meridian's analysts don't only write SQL any more. In the final episode: what happens when an AI agent asks for data?"

## Optional extensions (for a longer cut)

- **Request it instead:** have a non-fraud analyst request the dashboard in the Request app. Approval adds them to the Entra group, the same way as a policy.
- **Okta:** the same flow works with Okta groups.
- **APIs and agents:** register an API endpoint as a custom securable, and have an agent check Immuta's decision through the API or a webhook before acting.

## Objection handling

| Objection | Response |
| --- | --- |
| "Will Immuta mess with our existing Entra groups?" | "It only reads groups that match your prefix, never creates, renames or deletes them, and only manages Immuta-registered users. We recommend dedicated, empty groups." |
| "Why not just manage the Entra group directly?" | "Because then the dashboard has different rules from the data behind it. With Immuta, the same policies and guardrails apply to both, with one audit trail." |
| "What permissions does Immuta need in Entra?" | "Least privilege: `GroupMember.ReadWrite.All`, `Group.Read.All` and `User.Read.All`, only for the custom securables use case." |
| "Can one group cover several dashboards?" | "Each access group is declared on one securable, one to one. That keeps every grant traceable to a single policy decision." |

## Reset steps

1. Delete the `Fraud dashboard access` policy and confirm Sam leaves the Entra group.
2. Remove the custom securable and custom connection if you need a clean slate.

## Claims to verify before publishing

- Current UI path for registering identity platform connections and custom connections
- How long Entra group membership changes take to appear, so you can plan the edit (cut rather than wait on camera)
- How long Power BI takes to honour group changes (it can lag; pre-record the "after" shot if needed)

## Sources

- [Custom Securables Reference Guide (Immuta SaaS docs)](https://documentation.immuta.com/saas/configuration/integrations/custom-integrations/custom-securables-reference-guide)
