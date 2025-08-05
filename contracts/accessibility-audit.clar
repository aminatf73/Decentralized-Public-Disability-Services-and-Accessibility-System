;; Accessibility Audit Tracking Contract
;; Monitors compliance with ADA requirements in public buildings

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-BUILDING-NOT-FOUND (err u301))
(define-constant ERR-AUDIT-NOT-FOUND (err u302))
(define-constant ERR-INVALID-AUDIT-DATA (err u303))
(define-constant ERR-AUDIT-ALREADY-COMPLETED (err u304))
(define-constant ERR-INVALID-COMPLIANCE-SCORE (err u305))

;; Data Variables
(define-data-var next-building-id uint u1)
(define-data-var next-audit-id uint u1)
(define-data-var total-buildings uint u0)
(define-data-var total-audits uint u0)

;; Building Registry
(define-map buildings
  { building-id: uint }
  {
    name: (string-ascii 100),
    address: (string-ascii 200),
    building-type: (string-ascii 50),
    owner: principal,
    construction-year: uint,
    last-audit-date: (optional uint),
    compliance-status: (string-ascii 20),
    total-audits: uint
  }
)

;; Audit Records
(define-map audits
  { audit-id: uint }
  {
    building-id: uint,
    auditor: principal,
    audit-date: uint,
    compliance-score: uint,
    violations-found: uint,
    critical-violations: uint,
    status: (string-ascii 20),
    report-hash: (string-ascii 64),
    follow-up-required: bool,
    next-audit-due: uint
  }
)

;; Violation Tracking
(define-map violations
  { audit-id: uint, violation-id: uint }
  {
    violation-type: (string-ascii 100),
    severity: (string-ascii 20),
    description: (string-ascii 500),
    remediation-required: bool,
    remediation-deadline: uint,
    remediation-status: (string-ascii 20),
    remediation-cost: uint
  }
)

;; Authorized Auditors
(define-map authorized-auditors
  { auditor: principal }
  {
    authorized: bool,
    certification-level: (string-ascii 20),
    audits-completed: uint,
    certification-expiry: uint
  }
)

;; Building Owner Management
(define-map building-owners
  { owner: principal }
  {
    buildings-owned: uint,
    total-violations: uint,
    compliance-rating: uint,
    last-violation-date: (optional uint)
  }
)

;; Authorization Functions
(define-public (add-auditor (auditor principal) (certification-level (string-ascii 20)) (expiry uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-auditors
      { auditor: auditor }
      {
        authorized: true,
        certification-level: certification-level,
        audits-completed: u0,
        certification-expiry: expiry
      }
    )
    (ok true)
  )
)

;; Building Management
(define-public (register-building (name (string-ascii 100)) (address (string-ascii 200)) (building-type (string-ascii 50)) (construction-year uint))
  (let
    ((building-id (var-get next-building-id)))
    (asserts! (> construction-year u1900) ERR-INVALID-AUDIT-DATA)

    (map-set buildings
      { building-id: building-id }
      {
        name: name,
        address: address,
        building-type: building-type,
        owner: tx-sender,
        construction-year: construction-year,
        last-audit-date: none,
        compliance-status: "pending",
        total-audits: u0
      }
    )

    ;; Update owner record
    (match (map-get? building-owners { owner: tx-sender })
      existing-owner
        (map-set building-owners
          { owner: tx-sender }
          (merge existing-owner {
            buildings-owned: (+ (get buildings-owned existing-owner) u1)
          })
        )
      (map-set building-owners
        { owner: tx-sender }
        {
          buildings-owned: u1,
          total-violations: u0,
          compliance-rating: u100,
          last-violation-date: none
        }
      )
    )

    (var-set next-building-id (+ building-id u1))
    (var-set total-buildings (+ (var-get total-buildings) u1))
    (ok building-id)
  )
)

;; Audit Management
(define-public (schedule-audit (building-id uint) (audit-date uint))
  (let
    (
      (building (unwrap! (map-get? buildings { building-id: building-id }) ERR-BUILDING-NOT-FOUND))
      (auditor-auth (default-to { authorized: false, certification-level: "", audits-completed: u0, certification-expiry: u0 }
                                (map-get? authorized-auditors { auditor: tx-sender })))
      (audit-id (var-get next-audit-id))
    )
    (asserts! (get authorized auditor-auth) ERR-NOT-AUTHORIZED)
    (asserts! (> audit-date (unwrap-panic (get-block-info? time (- block-height u1)))) ERR-INVALID-AUDIT-DATA)

    (map-set audits
      { audit-id: audit-id }
      {
        building-id: building-id,
        auditor: tx-sender,
        audit-date: audit-date,
        compliance-score: u0,
        violations-found: u0,
        critical-violations: u0,
        status: "scheduled",
        report-hash: "",
        follow-up-required: false,
        next-audit-due: (+ audit-date u31536000)
      }
    )

    (var-set next-audit-id (+ audit-id u1))
    (var-set total-audits (+ (var-get total-audits) u1))
    (ok audit-id)
  )
)

(define-public (complete-audit (audit-id uint) (compliance-score uint) (violations-count uint) (critical-count uint) (report-hash (string-ascii 64)))
  (let
    (
      (audit (unwrap! (map-get? audits { audit-id: audit-id }) ERR-AUDIT-NOT-FOUND))
      (building-id (get building-id audit))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    (asserts! (is-eq (get auditor audit) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status audit) "scheduled") ERR-AUDIT-ALREADY-COMPLETED)
    (asserts! (<= compliance-score u100) ERR-INVALID-COMPLIANCE-SCORE)

    ;; Update audit record
    (map-set audits
      { audit-id: audit-id }
      (merge audit {
        compliance-score: compliance-score,
        violations-found: violations-count,
        critical-violations: critical-count,
        status: "completed",
        report-hash: report-hash,
        follow-up-required: (> critical-count u0)
      })
    )

    ;; Update building record
    (match (map-get? buildings { building-id: building-id })
      building
        (map-set buildings
          { building-id: building-id }
          (merge building {
            last-audit-date: (some current-time),
            compliance-status: (if (>= compliance-score u80) "compliant" "non-compliant"),
            total-audits: (+ (get total-audits building) u1)
          })
        )
      false
    )

    ;; Update auditor record
    (match (map-get? authorized-auditors { auditor: tx-sender })
      auditor-record
        (map-set authorized-auditors
          { auditor: tx-sender }
          (merge auditor-record {
            audits-completed: (+ (get audits-completed auditor-record) u1)
          })
        )
      false
    )

    ;; Update building owner record if violations found
    (if (> violations-count u0)
      (match (map-get? buildings { building-id: building-id })
        building
          (match (map-get? building-owners { owner: (get owner building) })
            owner-record
              (map-set building-owners
                { owner: (get owner building) }
                (merge owner-record {
                  total-violations: (+ (get total-violations owner-record) violations-count),
                  last-violation-date: (some current-time)
                })
              )
            false
          )
        false
      )
      true
    )

    (ok true)
  )
)

(define-public (add-violation (audit-id uint) (violation-id uint) (violation-type (string-ascii 100)) (severity (string-ascii 20)) (description (string-ascii 500)) (remediation-deadline uint))
  (let
    ((audit (unwrap! (map-get? audits { audit-id: audit-id }) ERR-AUDIT-NOT-FOUND)))
    (asserts! (is-eq (get auditor audit) tx-sender) ERR-NOT-AUTHORIZED)

    (map-set violations
      { audit-id: audit-id, violation-id: violation-id }
      {
        violation-type: violation-type,
        severity: severity,
        description: description,
        remediation-required: true,
        remediation-deadline: remediation-deadline,
        remediation-status: "pending",
        remediation-cost: u0
      }
    )
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-building-info (building-id uint))
  (map-get? buildings { building-id: building-id })
)

(define-read-only (get-audit-info (audit-id uint))
  (map-get? audits { audit-id: audit-id })
)

(define-read-only (get-violation-info (audit-id uint) (violation-id uint))
  (map-get? violations { audit-id: audit-id, violation-id: violation-id })
)

(define-read-only (get-auditor-info (auditor principal))
  (map-get? authorized-auditors { auditor: auditor })
)

(define-read-only (get-owner-info (owner principal))
  (map-get? building-owners { owner: owner })
)

(define-read-only (get-system-stats)
  {
    total-buildings: (var-get total-buildings),
    total-audits: (var-get total-audits),
    next-building-id: (var-get next-building-id),
    next-audit-id: (var-get next-audit-id)
  }
)
