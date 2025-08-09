;; Title: CreditLedger Protocol
;;
;; Summary:
;; Revolutionary Bitcoin-native credit infrastructure that transforms how 
;; digital lending works by creating tamper-proof credit histories on-chain.
;;
;; Description:
;; CreditLedger represents the next evolution in decentralized finance, 
;; pioneering a trustless credit ecosystem where borrowers earn reputation 
;; through verifiable on-chain behavior. Unlike traditional credit systems 
;; that rely on centralized authorities, this protocol harnesses the security 
;; of Bitcoin's underlying infrastructure through Stacks to create immutable 
;; credit profiles. Users progressively unlock better lending terms as they 
;; demonstrate financial responsibility, while lenders benefit from transparent 
;; risk assessment. The system dynamically adjusts collateral requirements and 
;; interest rates based on proven track records, creating powerful incentives 
;; for responsible borrowing while maintaining capital efficiency.

;; CONSTANTS & ERROR HANDLING

;; Contract administration
(define-constant CONTRACT-OWNER tx-sender)

;; Error codes for comprehensive error handling
(define-constant ERR-UNAUTHORIZED (err u1))
(define-constant ERR-INSUFFICIENT-BALANCE (err u2))
(define-constant ERR-INVALID-AMOUNT (err u3))
(define-constant ERR-LOAN-NOT-FOUND (err u4))
(define-constant ERR-LOAN-DEFAULTED (err u5))
(define-constant ERR-INSUFFICIENT-SCORE (err u6))
(define-constant ERR-ACTIVE-LOAN (err u7))
(define-constant ERR-NOT-DUE (err u8))
(define-constant ERR-INVALID-DURATION (err u9))
(define-constant ERR-INVALID-LOAN-ID (err u10))

;; Credit scoring parameters
(define-constant MIN-SCORE u50) ;; Starting credit floor
(define-constant MAX-SCORE u100) ;; Maximum achievable score
(define-constant MIN-LOAN-SCORE u70) ;; Minimum eligibility threshold

;; DATA STRUCTURES

;; Comprehensive user credit profiles with historical tracking
(define-map UserScores
  { user: principal }
  {
    score: uint,
    total-borrowed: uint,
    total-repaid: uint,
    loans-taken: uint,
    loans-repaid: uint,
    last-update: uint,
  }
)

;; Individual loan records with complete lifecycle tracking
(define-map Loans
  { loan-id: uint }
  {
    borrower: principal,
    amount: uint,
    collateral: uint,
    due-height: uint,
    interest-rate: uint,
    is-active: bool,
    is-defaulted: bool,
    repaid-amount: uint,
  }
)

;; User-to-loans relationship mapping for quick lookup
(define-map UserLoans
  { user: principal }
  { active-loans: (list 20 uint) }
)

;; PROTOCOL STATE VARIABLES

;; Global loan identifier sequence
(define-data-var next-loan-id uint u0)

;; Total protocol collateral tracking
(define-data-var total-stx-locked uint u0)

;; CORE PUBLIC FUNCTIONS

;; Initialize credit profile for new protocol participants
;; Creates foundation for credit building journey
(define-public (initialize-score)
  (let ((sender tx-sender))
    (asserts! (is-none (map-get? UserScores { user: sender })) ERR-UNAUTHORIZED)
    (ok (map-set UserScores { user: sender } {
      score: MIN-SCORE,
      total-borrowed: u0,
      total-repaid: u0,
      loans-taken: u0,
      loans-repaid: u0,
      last-update: stacks-block-height,
    }))
  )
)

;; Submit loan application with customizable terms
;; Validates creditworthiness and processes collateral
(define-public (request-loan
    (amount uint)
    (collateral uint)
    (duration uint)
  )
  (let (
      (sender tx-sender)
      (loan-id (+ (var-get next-loan-id) u1))
      (user-score (unwrap! (map-get? UserScores { user: sender }) ERR-UNAUTHORIZED))
      (active-loans (default-to { active-loans: (list) } (map-get? UserLoans { user: sender })))
    )
    ;; Comprehensive eligibility validation
    (asserts! (>= (get score user-score) MIN-LOAN-SCORE) ERR-INSUFFICIENT-SCORE)
    (asserts! (<= (len (get active-loans active-loans)) u5) ERR-ACTIVE-LOAN)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (and (> duration u0) (<= duration u52560)) ERR-INVALID-DURATION)
    ;; Maximum ~1 year duration based on 10-minute block intervals

    ;; Dynamic collateral calculation based on credit profile
    (let ((required-collateral (calculate-required-collateral amount (get score user-score))))
      (asserts! (>= collateral required-collateral) ERR-INSUFFICIENT-BALANCE)

      ;; Secure collateral transfer to protocol
      (try! (stx-transfer? collateral sender (as-contract tx-sender)))

      ;; Create immutable loan record
      (map-set Loans { loan-id: loan-id } {
        borrower: sender,
        amount: amount,
        collateral: collateral,
        due-height: (+ stacks-block-height duration),
        interest-rate: (calculate-interest-rate (get score user-score)),
        is-active: true,
        is-defaulted: false,
        repaid-amount: u0,
      })

      ;; Update user's active loan portfolio
      (try! (update-user-loans sender loan-id))

      ;; Disburse loan funds to borrower
      (as-contract (try! (stx-transfer? amount tx-sender sender)))

      ;; Update global protocol state
      (var-set next-loan-id loan-id)
      (var-set total-stx-locked (+ (var-get total-stx-locked) collateral))
      (ok loan-id)
    )
  )
)

;; Process loan repayments with automatic credit scoring
;; Supports both partial and full repayment scenarios
(define-public (repay-loan
    (loan-id uint)
    (amount uint)
  )
  (let (
      (sender tx-sender)
      (loan (unwrap! (map-get? Loans { loan-id: loan-id }) ERR-LOAN-NOT-FOUND))
    )
    ;; Validate repayment authorization and loan status
    (asserts! (is-eq sender (get borrower loan)) ERR-UNAUTHORIZED)
    (asserts! (get is-active loan) ERR-LOAN-NOT-FOUND)
    (asserts! (not (get is-defaulted loan)) ERR-LOAN-DEFAULTED)
    (asserts! (<= loan-id (var-get next-loan-id)) ERR-INVALID-LOAN-ID)

    ;; Calculate outstanding balance with accrued interest
    (let ((total-due (calculate-total-due loan)))
      (asserts! (>= amount u0) ERR-INVALID-AMOUNT)

      ;; Process repayment transfer
      (try! (stx-transfer? amount sender (as-contract tx-sender)))

      ;; Update loan repayment status
      (let ((new-repaid-amount (+ (get repaid-amount loan) amount)))
        (map-set Loans { loan-id: loan-id }
          (merge loan {
            repaid-amount: new-repaid-amount,
            is-active: (< new-repaid-amount total-due),
          })
        )

        ;; Complete loan closure process if fully repaid
        (if (>= new-repaid-amount total-due)
          (begin
            ;; Reward creditworthy behavior
            (try! (update-credit-score sender true loan))
            ;; Return collateral to borrower
            (as-contract (try! (stx-transfer? (get collateral loan) tx-sender sender)))
            ;; Update global collateral tracking
            (var-set total-stx-locked
              (- (var-get total-stx-locked) (get collateral loan))
            )
          )
          true
        )
        (ok true)
      )
    )
  )
)

;; PRIVATE CALCULATION FUNCTIONS

;; Dynamic collateral calculation engine
;; Higher credit scores unlock lower collateral requirements
(define-private (calculate-required-collateral
    (amount uint)
    (score uint)
  )
  (let ((collateral-ratio (- u100 (/ (* score u50) u100))))
    (/ (* amount collateral-ratio) u100)
  )
)

;; Adaptive interest rate calculation
;; Credit scores directly influence borrowing costs
(define-private (calculate-interest-rate (score uint))
  (let ((base-rate u10))
    (- base-rate (/ (* score u5) u100))
  )
)

;; Total debt calculation including compound interest
(define-private (calculate-total-due (loan {
  borrower: principal,
  amount: uint,
  collateral: uint,
  due-height: uint,
  interest-rate: uint,
  is-active: bool,
  is-defaulted: bool,
  repaid-amount: uint,
}))
  (let ((interest (* (get amount loan) (get interest-rate loan))))
    (+ (get amount loan) (/ interest u100))
  )
)

;; Credit score evolution algorithm
;; Successful repayments build credit, defaults damage it
(define-private (update-credit-score
    (user principal)
    (success bool)
    (loan {
      borrower: principal,
      amount: uint,
      collateral: uint,
      due-height: uint,
      interest-rate: uint,
      is-active: bool,
      is-defaulted: bool,
      repaid-amount: uint,
    })
  )
  (let (
      (current-score (unwrap! (map-get? UserScores { user: user }) ERR-UNAUTHORIZED))
      (new-score (if success
        (if (<= (+ (get score current-score) u2) MAX-SCORE)
          (+ (get score current-score) u2)
          MAX-SCORE
        )
        (if (>= (- (get score current-score) u10) MIN-SCORE)
          (- (get score current-score) u10)
          MIN-SCORE
        )
      ))
    )
    ;; Update profile based on loan outcome
    (if success
      (map-set UserScores { user: user }
        (merge current-score {
          score: new-score,
          total-repaid: (+ (get total-repaid current-score) (get amount loan)),
          loans-repaid: (+ (get loans-repaid current-score) u1),
          last-update: stacks-block-height,
        })
      )
      (map-set UserScores { user: user }
        (merge current-score {
          score: new-score,
          last-update: stacks-block-height,
        })
      )
    )
    (ok true)
  )
)

;; Active loan portfolio management
(define-private (update-user-loans
    (user principal)
    (loan-id uint)
  )
  (let ((user-loans (default-to { active-loans: (list) } (map-get? UserLoans { user: user }))))
    (map-set UserLoans { user: user } { active-loans: (unwrap! (as-max-len? (append (get active-loans user-loans) loan-id) u20)
      ERR-ACTIVE-LOAN
    ) }
    )
    (ok true)
  )
)

;; READ-ONLY INTERFACE FUNCTIONS

;; Retrieve comprehensive user credit profile
(define-read-only (get-user-score (user principal))
  (map-get? UserScores { user: user })
)

;; Access detailed loan information
(define-read-only (get-loan (loan-id uint))
  (map-get? Loans { loan-id: loan-id })
)

;; Query user's current loan portfolio
(define-read-only (get-user-active-loans (user principal))
  (map-get? UserLoans { user: user })
)

;; ADMINISTRATIVE FUNCTIONS

;; Process loan defaults for overdue obligations
;; Restricted to authorized protocol administrators
(define-public (mark-loan-defaulted (loan-id uint))
  (let ((loan (unwrap! (map-get? Loans { loan-id: loan-id }) ERR-LOAN-NOT-FOUND)))
    ;; Verify administrative privileges
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (>= stacks-block-height (get due-height loan)) ERR-NOT-DUE)
    (asserts! (get is-active loan) ERR-LOAN-NOT-FOUND)
    (asserts! (<= loan-id (var-get next-loan-id)) ERR-INVALID-LOAN-ID)

    ;; Execute default procedures
    (map-set Loans { loan-id: loan-id }
      (merge loan {
        is-defaulted: true,
        is-active: false,
      })
    )

    ;; Apply credit score penalties
    (try! (update-credit-score (get borrower loan) false loan))
    (ok true)
  )
)
