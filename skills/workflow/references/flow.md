# Lead / Dev / QA flow

Diagram of the rules in `../SKILL.md`.

```mermaid
flowchart TD
    EG{Design-heavy feature?} -- yes --> EG1["/egm-brainstorm → /egm-draft →<br/>/egm-review (EGM, separate plugin)<br/>— design_draft.md"]
    EG -- no --> SK
    EG1 --> SK["/speckit-specify → /speckit-plan →<br/>/speckit-tasks — tasks.md"]
    SK --> A([Task from tasks.md])
    A --> B{Foundational, needs decisions<br/>in conversation, or trivial?}
    B -- yes --> L[Lead does it in the main session<br/>trivial: only after the user agrees — rule 2]
    B -- no --> C[Lead tells the user which agent<br/>gets which task — rule 1]
    C --> D{User approves?}
    D -- no --> X([Stop / re-plan])
    D -- yes --> W[Check git worktree list;<br/>Base = lead's local HEAD — rule 9]
    W --> R{Task tag}
    R -- "[light]" --> DL[dev-light]
    R -- "[tests]" --> DT[dev-tests]
    R -- other --> DV[dev]
    DL -- ESCALATE --> DV
    DT -- ESCALATE --> DV
    DL --> REP[Dev report on disk<br/>TASK-dev.md]
    DT --> REP
    DV --> REP
    REP --> DN{Report lists<br/>Decisions needed?}
    DN -- yes --> SP{Spec / tasks answer it?<br/>rule 10}
    SP -- yes --> SM
    SP -- no --> U1[Lead asks the user,<br/>one question at a time;<br/>answer goes into spec]
    U1 --> U2{Tests must change?}
    U2 -- yes --> SM[SendMessage answers<br/>to the same agent]
    SM --> REP
    U2 -- no --> QA
    DN -- no --> QA[qa reviews: base, diff scope,<br/>spec, constitution, full suite]
    QA --> V{Verdict}
    V -- "FAIL: critical/major" --> CAP{Fix rounds < max?}
    CAP -- yes --> FX[Same agent fixes exactly the findings<br/>as QA wrote them — no lead fix]
    FX --> QA
    CAP -- no --> UX([Stop: bring findings to the user])
    V -- "PASS with minors" --> MF[Same agent fixes the minors<br/>without asking — one pass]
    MF --> QM[qa re-reviews the fix once]
    QM --> G
    V -- "PASS, no findings" --> G[Commit gate — rule 7:<br/>merge worktree changes,<br/>lead runs the test command,<br/>graphify update . if present,<br/>save TASK-qa.md, update progress.md]
    L --> G2
    G --> G2{User OK?}
    G2 -- yes --> CM[Lead commits — agents never commit]
    CM --> CL[Remove worktree + branch,<br/>git worktree prune]
    CL --> N([Next task — ask again])
    CL -. user ends the session .-> H([Handoff — rule 11])
```

