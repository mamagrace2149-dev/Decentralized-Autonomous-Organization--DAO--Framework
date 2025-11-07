# Decentralized Autonomous Organization (DAO) Framework

A minimal, clean Clarity smart contract for a DAO with membership, proposals, single-vote governance, quorum, and finalization.

- Membership: open register/leave
- Proposals: title + details, block-based voting window
- Voting: 1 member = 1 vote (for/against)
- Quorum: minimum total votes required
- Finalization: marks proposals executed and returns pass/fail

✅ Uses stacks-block-height for timing

## Quickstart

1) Install Clarinet and check

```bash
clarinet --version
```

2) Compile

```bash
clarinet check
```

3) Normalize line endings on Windows (recommended)

```powershell
(Get-Content "contracts\Decentralized-Autonomous-Organization--DAO--Framework.clar" -Raw).Replace("`r`n", "`n") | Set-Content "contracts\Decentralized-Autonomous-Organization--DAO--Framework.clar" -NoNewline
(Get-Content "Clarinet.toml" -Raw).Replace("`r`n", "`n") | Set-Content "Clarinet.toml" -NoNewline
```

## Contract

- File: `contracts/Decentralized-Autonomous-Organization--DAO--Framework.clar`
- Name: `Decentralized-Autonomous-Organization--DAO--Framework`

## Public functions

- `initialize(gov: principal) -> (response bool uint)`
- `register() -> (response bool uint)`
- `leave() -> (response bool uint)`
- `propose(title: (string-utf8 80), details: (string-utf8 200)) -> (response uint uint)`
- `vote(id: uint, support: bool) -> (response bool uint)`
- `cancel-proposal(id: uint) -> (response bool uint)`
- `finalize(id: uint) -> (response bool uint)`
- `set-params(new-period: uint, new-quorum: uint) -> (response bool uint)`

## Read-only functions

- `get-initialized() -> bool`
- `get-governor() -> principal`
- `get-member-count() -> uint`
- `get-next-proposal-id() -> uint`
- `get-voting-period() -> uint`
- `get-quorum() -> uint`
- `current-height() -> uint`
- `is-member(who: principal) -> bool`
- `proposal-open(id: uint) -> bool`
- `get-proposal(id: uint) -> (optional (tuple ...))`
- `get-vote(id: uint, who: principal) -> (optional (tuple (choice bool)))`
- `get-params() -> (tuple (voting-period uint) (quorum uint))`
- `can-vote(id: uint, who: principal) -> bool`
- `proposal-status(id: uint) -> (optional (tuple (open bool) (executed bool) (canceled bool) (start uint) (end uint) (for-count uint) (against-count uint)))`

## Typical flow

1) Initialize once by the deployer or chosen governor

```bash
clarinet console
```

```clarity
(contract-call? .Decentralized-Autonomous-Organization--DAO--Framework initialize 'ST3J2GVMMM2R07ZFBJDWTYEYAR8FZH5WKDTFJ9AHA)
```

2) Members register

```clarity
(contract-call? .Decentralized-Autonomous-Organization--DAO--Framework register)
```

3) Create a proposal

```clarity
(contract-call? .Decentralized-Autonomous-Organization--DAO--Framework propose u"Upgrade rules" u"Increase voting-period to 200 blocks")
```

4) Vote

```clarity
(contract-call? .Decentralized-Autonomous-Organization--DAO--Framework vote u1 true)
```

5) Finalize after the end height

```clarity
(contract-call? .Decentralized-Autonomous-Organization--DAO--Framework finalize u1)
```

6) Update parameters (governor only)

```clarity
(contract-call? .Decentralized-Autonomous-Organization--DAO--Framework set-params u200 u2)
```

## Notes

- Voting window is based on `stacks-block-height`.
- Quorum is the minimum number of votes (for + against) needed.
- One account = one vote per proposal.

## Errors

- `u101` already initialized
- `u102` not governor
- `u103` already member
- `u104` not member
- `u105` not found
- `u106` already voted
- `u107` not open
- `u108` too early
- `u109` canceled
- `u110` executed

## Emoji cheatsheet

- 🏛️ DAO governance
- 🗳️ Voting
- ⏳ Block-based timing
- ✅ Finalization
- ⚙️ Parameters
