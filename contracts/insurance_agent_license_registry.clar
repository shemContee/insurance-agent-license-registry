;; title: insurance_agent_license_registry
;; version: 1.0.0
;; summary: Smart contract for Insurance Agent License Registry

;; Error codes
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-LICENSE u402)
(define-constant ERR-ALREADY-EXISTS u403)
(define-constant ERR-EXPIRED u405)

;; Data structures
(define-map agents
  { agent-id: principal }
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    state: (string-ascii 2),
    license-type: (string-ascii 20),
    issued-at: uint,
    expires-at: uint,
    is-active: bool
  }
)

(define-map license-registry
  { license-number: (string-ascii 50) }
  {
    agent-principal: principal,
    verified: bool,
    verified-at: uint
  }
)

(define-data-var total-agents uint u0)
(define-data-var contract-owner principal tx-sender)

;; Register new insurance agent
(define-public (register-agent (agent-id principal) (name (string-ascii 100)) (license-number (string-ascii 50)) (state (string-ascii 2)) (license-type (string-ascii 20)) (expires-at uint))
  (let ((existing (map-get? agents { agent-id: agent-id })))
    (if (is-some existing)
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set agents
          { agent-id: agent-id }
          {
            name: name,
            license-number: license-number,
            state: state,
            license-type: license-type,
            issued-at: burn-block-height,
            expires-at: expires-at,
            is-active: true
          }
        )
        (map-set license-registry
          { license-number: license-number }
          {
            agent-principal: agent-id,
            verified: false,
            verified-at: u0
          }
        )
        (var-set total-agents (+ (var-get total-agents) u1))
        (ok true)
      )
    )
  )
)

;; Verify license by contract owner
(define-public (verify-license (license-number (string-ascii 50)))
  (if (not (is-eq tx-sender (var-get contract-owner)))
    (err ERR-UNAUTHORIZED)
    (let ((license (map-get? license-registry { license-number: license-number })))
      (if (is-none license)
        (err ERR-NOT-FOUND)
        (begin
          (map-set license-registry
            { license-number: license-number }
            {
              agent-principal: (get agent-principal (unwrap! license (err ERR-NOT-FOUND))),
              verified: true,
              verified-at: burn-block-height
            }
          )
          (ok true)
        )
      )
    )
  )
)

;; Revoke agent license
(define-public (revoke-agent (agent-id principal))
  (if (not (is-eq tx-sender (var-get contract-owner)))
    (err ERR-UNAUTHORIZED)
    (let ((agent (map-get? agents { agent-id: agent-id })))
      (if (is-none agent)
        (err ERR-NOT-FOUND)
        (begin
          (map-set agents
            { agent-id: agent-id }
            (merge (unwrap! agent (err ERR-NOT-FOUND)) { is-active: false })
          )
          (ok true)
        )
      )
    )
  )
)

;; Query: Get agent details
(define-read-only (get-agent (agent-id principal))
  (map-get? agents { agent-id: agent-id })
)

;; Query: Check if license is verified
(define-read-only (is-license-verified (license-number (string-ascii 50)))
  (let ((license (map-get? license-registry { license-number: license-number })))
    (if (is-some license)
      (ok (get verified (unwrap! license (err ERR-NOT-FOUND))))
      (err ERR-NOT-FOUND)
    )
  )
)

;; Query: Get total registered agents
(define-read-only (get-total-agents)
  (ok (var-get total-agents))
)
