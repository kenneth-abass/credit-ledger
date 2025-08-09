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