;; Transplant Coordination Contract
;; Facilitates secure communication, organ matching, and transplant scheduling

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-TRANSPLANT-NOT-FOUND (err u401))
(define-constant ERR-INVALID-INPUT (err u402))
(define-constant ERR-ORGAN-NOT-AVAILABLE (err u403))
(define-constant ERR-PATIENT-NOT-ELIGIBLE (err u404))
(define-constant ERR-CENTER-NOT-AUTHORIZED (err u405))
(define-constant ERR-MATCH-EXPIRED (err u406))
(define-constant ERR-INVALID-STATUS (err u407))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Match compatibility thresholds
(define-constant MIN-COMPATIBILITY-SCORE u70)
(define-constant CRITICAL-MATCH-SCORE u90)
(define-constant MATCH-EXPIRY-HOURS u6) ;; 6 hours to respond to match

;; Data structures
(define-map transplant-centers
  { center-id: principal }
  {
    name: (string-ascii 100),
    location: (string-ascii 100),
    license-number: (string-ascii 50),
    specializations: (list 10 (string-ascii 20)),
    capacity: uint,
    current-load: uint,
    success-rate: uint, ;; Percentage
    authorized-at: uint,
    is-active: bool,
    contact-info: (string-ascii 200)
  }
)

(define-map organ-matches
  { match-id: uint }
  {
    organ-id: uint,
    patient-id: uint,
    donor-id: uint,
    compatibility-score: uint,
    distance-score: uint,
    urgency-score: uint,
    final-match-score: uint,
    created-at: uint,
    expires-at: uint,
    status: (string-ascii 20), ;; "pending", "accepted", "declined", "expired", "completed"
    matched-by: principal,
    recipient-center: principal,
    donor-center: principal
  }
)

(define-map transplant-procedures
  { procedure-id: uint }
  {
    match-id: uint,
    organ-id: uint,
    patient-id: uint,
    scheduled-at: uint,
    actual-start: uint,
    actual-end: uint,
    performing-center: principal,
    surgical-team: (string-ascii 200),
    procedure-notes: (string-ascii 500),
    status: (string-ascii 20), ;; "scheduled", "in-progress", "completed", "cancelled", "failed"
    complications: (string-ascii 300),
    outcome: (string-ascii 20) ;; "successful", "failed", "partial"
  }
)

(define-map secure-communications
  { message-id: uint }
  {
    from-center: principal,
    to-center: principal,
    message-type: (string-ascii 30), ;; "match-offer", "acceptance", "decline", "update", "emergency"
    subject: (string-ascii 100),
    content-hash: (buff 32), ;; Hash of encrypted content
    related-match: (optional uint),
    related-procedure: (optional uint),
    sent-at: uint,
    read-at: (optional uint),
    priority: uint, ;; 1-5 scale
    requires-response: bool
  }
)

(define-map cross-match-results
  { test-id: uint }
  {
    patient-id: uint,
    donor-id: uint,
    test-type: (string-ascii 30), ;; "preliminary", "final", "emergency"
    compatibility-percentage: uint,
    hla-match-level: uint, ;; 0-6 antigen matches
    antibody-reaction: bool,
    test-date: uint,
    tested-by: principal,
    lab-notes: (string-ascii 300),
    approved-for-transplant: bool
  }
)

;; Data variables
(define-data-var next-match-id uint u1)
(define-data-var next-procedure-id uint u1)
(define-data-var next-message-id uint u1)
(define-data-var next-test-id uint u1)
(define-data-var total-matches uint u0)
(define-data-var successful-transplants uint u0)

;; Authorization functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-authorized-center (center principal))
  (match (map-get? transplant-centers { center-id: center })
    center-data (get is-active center-data)
    false
  )
)

;; Center management
(define-public (register-transplant-center
  (center principal)
  (name (string-ascii 100))
  (location (string-ascii 100))
  (license-number (string-ascii 50))
  (specializations (list 10 (string-ascii 20)))
  (capacity uint)
  (contact-info (string-ascii 200)))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len location) u0) ERR-INVALID-INPUT)
    (asserts! (> (len license-number) u0) ERR-INVALID-INPUT)
    (asserts! (> capacity u0) ERR-INVALID-INPUT)

    (map-set transplant-centers
      { center-id: center }
      {
        name: name,
        location: location,
        license-number: license-number,
        specializations: specializations,
        capacity: capacity,
        current-load: u0,
        success-rate: u0,
        authorized-at: block-height,
        is-active: true,
        contact-info: contact-info
      }
    )
    (ok true)
  )
)

;; Organ matching functions
(define-public (create-organ-match
  (organ-id uint)
  (patient-id uint)
  (donor-id uint)
  (recipient-center principal)
  (donor-center principal))
  (let
    (
      (match-id (var-get next-match-id))
      (current-time block-height)
      (expires-at (+ current-time MATCH-EXPIRY-HOURS))
      (compatibility-score (calculate-compatibility-score patient-id donor-id))
      (distance-score (calculate-distance-score recipient-center donor-center))
      (urgency-score (get-patient-urgency-score patient-id))
      (final-score (calculate-final-match-score compatibility-score distance-score urgency-score))
    )
    (begin
      (asserts! (is-authorized-center tx-sender) ERR-NOT-AUTHORIZED)
      (asserts! (>= compatibility-score MIN-COMPATIBILITY-SCORE) ERR-PATIENT-NOT-ELIGIBLE)
      (asserts! (is-authorized-center recipient-center) ERR-CENTER-NOT-AUTHORIZED)
      (asserts! (is-authorized-center donor-center) ERR-CENTER-NOT-AUTHORIZED)

      (map-set organ-matches
        { match-id: match-id }
        {
          organ-id: organ-id,
          patient-id: patient-id,
          donor-id: donor-id,
          compatibility-score: compatibility-score,
          distance-score: distance-score,
          urgency-score: urgency-score,
          final-match-score: final-score,
          created-at: current-time,
          expires-at: expires-at,
          status: "pending",
          matched-by: tx-sender,
          recipient-center: recipient-center,
          donor-center: donor-center
        }
      )

      (var-set next-match-id (+ match-id u1))
      (var-set total-matches (+ (var-get total-matches) u1))

      ;; Send notification to recipient center
      (try! (send-match-notification match-id recipient-center))
      (ok match-id)
    )
  )
)

(define-public (respond-to-match
  (match-id uint)
  (response (string-ascii 20)) ;; "accepted" or "declined"
  (notes (string-ascii 200)))
  (let
    (
      (match-data (unwrap! (map-get? organ-matches { match-id: match-id }) ERR-TRANSPLANT-NOT-FOUND))
    )
    (begin
      (asserts! (is-eq tx-sender (get recipient-center match-data)) ERR-NOT-AUTHORIZED)
      (asserts! (is-eq (get status match-data) "pending") ERR-INVALID-STATUS)
      (asserts! (< block-height (get expires-at match-data)) ERR-MATCH-EXPIRED)

      (map-set organ-matches
        { match-id: match-id }
        (merge match-data {
          status: response
        })
      )

      ;; Fixed type mismatch by handling accepted response separately
      (if (is-eq response "accepted")
        (begin
          (try! (schedule-transplant-procedure match-id))
          true
        )
        true
      )

      ;; Send response notification
      (try! (send-response-notification match-id (get donor-center match-data) response))
      (ok true)
    )
  )
)

(define-public (schedule-transplant-procedure
  (match-id uint))
  (let
    (
      (procedure-id (var-get next-procedure-id))
      (match-data (unwrap! (map-get? organ-matches { match-id: match-id }) ERR-TRANSPLANT-NOT-FOUND))
      (scheduled-time (+ block-height u12)) ;; Schedule 12 blocks ahead
    )
    (begin
      (asserts! (is-authorized-center tx-sender) ERR-NOT-AUTHORIZED)
      (asserts! (is-eq (get status match-data) "accepted") ERR-INVALID-STATUS)

      (map-set transplant-procedures
        { procedure-id: procedure-id }
        {
          match-id: match-id,
          organ-id: (get organ-id match-data),
          patient-id: (get patient-id match-data),
          scheduled-at: scheduled-time,
          actual-start: u0,
          actual-end: u0,
          performing-center: tx-sender,
          surgical-team: "",
          procedure-notes: "",
          status: "scheduled",
          complications: "",
          outcome: ""
        }
      )

      (var-set next-procedure-id (+ procedure-id u1))
      (ok procedure-id)
    )
  )
)

(define-public (update-procedure-status
  (procedure-id uint)
  (new-status (string-ascii 20))
  (notes (string-ascii 500))
  (complications (string-ascii 300)))
  (let
    (
      (procedure-data (unwrap! (map-get? transplant-procedures { procedure-id: procedure-id }) ERR-TRANSPLANT-NOT-FOUND))
    )
    (begin
      (asserts! (is-eq tx-sender (get performing-center procedure-data)) ERR-NOT-AUTHORIZED)

      (map-set transplant-procedures
        { procedure-id: procedure-id }
        (merge procedure-data {
          status: new-status,
          procedure-notes: notes,
          complications: complications,
          actual-start: (if (is-eq new-status "in-progress") block-height (get actual-start procedure-data)),
          actual-end: (if (is-eq new-status "completed") block-height (get actual-end procedure-data))
        })
      )

      ;; Update success counter if completed successfully
      (if (is-eq new-status "completed")
        (var-set successful-transplants (+ (var-get successful-transplants) u1))
        true
      )

      (ok true)
    )
  )
)

;; Communication functions
(define-public (send-secure-message
  (to-center principal)
  (message-type (string-ascii 30))
  (subject (string-ascii 100))
  (content-hash (buff 32))
  (related-match (optional uint))
  (related-procedure (optional uint))
  (priority uint)
  (requires-response bool))
  (let
    (
      (message-id (var-get next-message-id))
    )
    (begin
      (asserts! (is-authorized-center tx-sender) ERR-NOT-AUTHORIZED)
      (asserts! (is-authorized-center to-center) ERR-CENTER-NOT-AUTHORIZED)
      (asserts! (> (len subject) u0) ERR-INVALID-INPUT)
      (asserts! (and (>= priority u1) (<= priority u5)) ERR-INVALID-INPUT)

      (map-set secure-communications
        { message-id: message-id }
        {
          from-center: tx-sender,
          to-center: to-center,
          message-type: message-type,
          subject: subject,
          content-hash: content-hash,
          related-match: related-match,
          related-procedure: related-procedure,
          sent-at: block-height,
          read-at: none,
          priority: priority,
          requires-response: requires-response
        }
      )

      (var-set next-message-id (+ message-id u1))
      (ok message-id)
    )
  )
)

(define-public (mark-message-read (message-id uint))
  (let
    (
      (message-data (unwrap! (map-get? secure-communications { message-id: message-id }) ERR-TRANSPLANT-NOT-FOUND))
    )
    (begin
      (asserts! (is-eq tx-sender (get to-center message-data)) ERR-NOT-AUTHORIZED)
      (asserts! (is-none (get read-at message-data)) ERR-INVALID-INPUT)

      (map-set secure-communications
        { message-id: message-id }
        (merge message-data {
          read-at: (some block-height)
        })
      )
      (ok true)
    )
  )
)

;; Cross-match testing
(define-public (record-crossmatch-result
  (patient-id uint)
  (donor-id uint)
  (test-type (string-ascii 30))
  (compatibility-percentage uint)
  (hla-match-level uint)
  (antibody-reaction bool)
  (lab-notes (string-ascii 300)))
  (let
    (
      (test-id (var-get next-test-id))
      (approved (and (>= compatibility-percentage u70)
                    (>= hla-match-level u4)
                    (not antibody-reaction)))
    )
    (begin
      (asserts! (is-authorized-center tx-sender) ERR-NOT-AUTHORIZED)
      (asserts! (<= compatibility-percentage u100) ERR-INVALID-INPUT)
      (asserts! (<= hla-match-level u6) ERR-INVALID-INPUT)

      (map-set cross-match-results
        { test-id: test-id }
        {
          patient-id: patient-id,
          donor-id: donor-id,
          test-type: test-type,
          compatibility-percentage: compatibility-percentage,
          hla-match-level: hla-match-level,
          antibody-reaction: antibody-reaction,
          test-date: block-height,
          tested-by: tx-sender,
          lab-notes: lab-notes,
          approved-for-transplant: approved
        }
      )

      (var-set next-test-id (+ test-id u1))
      (ok test-id)
    )
  )
)

;; Helper functions
(define-private (calculate-compatibility-score (patient-id uint) (donor-id uint))
  ;; Simplified compatibility calculation
  ;; In practice, this would integrate with other contracts and medical data
  u85
)

(define-private (calculate-distance-score (center1 principal) (center2 principal))
  ;; Simplified distance calculation
  ;; In practice, would use geographic coordinates
  u75
)

(define-private (get-patient-urgency-score (patient-id uint))
  ;; Would integrate with waiting-list contract
  u80
)

(define-private (calculate-final-match-score (compatibility uint) (distance uint) (urgency uint))
  (/ (+ (* compatibility u5) (* distance u2) (* urgency u3)) u10)
)

(define-private (send-match-notification (match-id uint) (recipient-center principal))
  (send-secure-message
    recipient-center
    "match-offer"
    "New Organ Match Available"
    0x0000000000000000000000000000000000000000000000000000000000000000
    (some match-id)
    none
    u4
    true)
)

(define-private (send-response-notification (match-id uint) (donor-center principal) (response (string-ascii 20)))
  (send-secure-message
    donor-center
    "response"
    "Match Response Received"
    0x0000000000000000000000000000000000000000000000000000000000000000
    (some match-id)
    none
    u3
    false)
)

;; Read-only functions
(define-read-only (get-transplant-center-info (center-id principal))
  (map-get? transplant-centers { center-id: center-id })
)

(define-read-only (get-organ-match (match-id uint))
  (map-get? organ-matches { match-id: match-id })
)

(define-read-only (get-transplant-procedure (procedure-id uint))
  (map-get? transplant-procedures { procedure-id: procedure-id })
)

(define-read-only (get-secure-message (message-id uint))
  (let
    (
      (message-data (map-get? secure-communications { message-id: message-id }))
    )
    (match message-data
      msg (if (or (is-eq tx-sender (get from-center msg))
                 (is-eq tx-sender (get to-center msg)))
             (some msg)
             none)
      none
    )
  )
)

(define-read-only (get-crossmatch-result (test-id uint))
  (map-get? cross-match-results { test-id: test-id })
)

(define-read-only (get-matches-for-center (center principal))
  ;; Replaced invalid range function with fold-based iteration
  (fold check-match-for-center (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20) (list))
)

(define-read-only (get-pending-matches-for-center (center principal))
  ;; Replaced invalid range function with fold-based iteration
  (fold check-pending-match-for-center (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20) (list))
)

(define-read-only (get-unread-messages-for-center (center principal))
  ;; Replaced invalid range function with fold-based iteration
  (fold check-unread-message-for-center (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20) (list))
)

(define-read-only (get-total-matches)
  (var-get total-matches)
)

(define-read-only (get-successful-transplants)
  (var-get successful-transplants)
)

(define-read-only (get-center-success-rate (center principal))
  (match (map-get? transplant-centers { center-id: center })
    center-data (get success-rate center-data)
    u0
  )
)

(define-read-only (is-center-authorized (center principal))
  (is-authorized-center center)
)

;; Helper functions for fold operations
(define-private (check-match-for-center (match-id uint) (acc (list 20 uint)))
  (match (map-get? organ-matches { match-id: match-id })
    match-data (if (or (is-eq (get recipient-center match-data) tx-sender)
                      (is-eq (get donor-center match-data) tx-sender))
                  (unwrap-panic (as-max-len? (append acc match-id) u20))
                  acc)
    acc
  )
)

(define-private (check-pending-match-for-center (match-id uint) (acc (list 20 uint)))
  (match (map-get? organ-matches { match-id: match-id })
    match-data (if (and (is-eq (get recipient-center match-data) tx-sender)
                       (is-eq (get status match-data) "pending")
                       (< block-height (get expires-at match-data)))
                  (unwrap-panic (as-max-len? (append acc match-id) u20))
                  acc)
    acc
  )
)

(define-private (check-unread-message-for-center (message-id uint) (acc (list 20 uint)))
  (match (map-get? secure-communications { message-id: message-id })
    message-data (if (and (is-eq (get to-center message-data) tx-sender)
                         (is-none (get read-at message-data)))
                    (unwrap-panic (as-max-len? (append acc message-id) u20))
                    acc)
    acc
  )
)
