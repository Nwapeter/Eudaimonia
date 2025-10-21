;; Eudaimonia NFT Marketplace
;; A comprehensive NFT marketplace with auctions, fixed-price sales, royalties, and fractional ownership
;; Novel Feature: Fractional NFT ownership with governance and profit-sharing

;; ============================================
;; Traits
;; ============================================

(define-trait nft-trait
  (
    (transfer (uint principal principal) (response bool uint))
    (get-owner (uint) (response (optional principal) uint))
  )
)

;; ============================================
;; Constants
;; ============================================

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-listing-not-found (err u102))
(define-constant err-auction-not-found (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-auction-ended (err u105))
(define-constant err-auction-active (err u106))
(define-constant err-bid-too-low (err u107))
(define-constant err-transfer-failed (err u108))
(define-constant err-already-listed (err u109))
(define-constant err-invalid-royalty (err u110))
(define-constant err-invalid-duration (err u111))
(define-constant err-fraction-not-found (err u112))
(define-constant err-insufficient-shares (err u113))
(define-constant err-sale-not-approved (err u114))
(define-constant err-invalid-shares (err u115))
(define-constant err-not-fractionalized (err u116))
(define-constant err-still-fractionalized (err u117))
(define-constant err-payment-failed (err u118))

(define-constant platform-fee u250) ;; 2.5% (basis points)
(define-constant max-royalty u1000) ;; 10% max royalty
(define-constant min-auction-duration u144) ;; ~1 day in blocks
(define-constant max-auction-duration u4320) ;; ~30 days in blocks
(define-constant min-bid-increment u500) ;; 5% minimum bid increment

;; ============================================
;; Data Variables
;; ============================================

(define-data-var listing-nonce uint u0)
(define-data-var auction-nonce uint u0)
(define-data-var fraction-nonce uint u0)
(define-data-var platform-treasury principal contract-owner)
(define-data-var marketplace-enabled bool true)

;; ============================================
;; Data Maps
;; ============================================

;; Fixed-price listings
(define-map listings
  { listing-id: uint }
  {
    nft-contract: principal,
    token-id: uint,
    seller: principal,
    price: uint,
    royalty-percent: uint,
    royalty-recipient: principal,
    active: bool,
    listed-at: uint
  }
)

;; NFT to listing mapping (prevents double listing)
(define-map nft-to-listing
  { nft-contract: principal, token-id: uint }
  { listing-id: uint }
)

;; Auctions
(define-map auctions
  { auction-id: uint }
  {
    nft-contract: principal,
    token-id: uint,
    seller: principal,
    starting-price: uint,
    current-bid: uint,
    highest-bidder: (optional principal),
    royalty-percent: uint,
    royalty-recipient: principal,
    end-block: uint,
    active: bool,
    created-at: uint
  }
)

;; NFT to auction mapping
(define-map nft-to-auction
  { nft-contract: principal, token-id: uint }
  { auction-id: uint }
)

;; Fractional NFT ownership
(define-map fractional-nfts
  { fraction-id: uint }
  {
    nft-contract: principal,
    token-id: uint,
    total-shares: uint,
    share-price: uint,
    vault-holder: principal,
    active: bool,
    created-at: uint
  }
)

;; Share ownership tracking
(define-map share-balances
  { fraction-id: uint, holder: principal }
  { shares: uint }
)

;; Fractional sale proposals (governance)
(define-map sale-proposals
  { fraction-id: uint, proposal-id: uint }
  {
    proposer: principal,
    sale-price: uint,
    votes-for: uint,
    votes-against: uint,
    voting-ends: uint,
    executed: bool
  }
)

;; User voting records
(define-map user-votes
  { fraction-id: uint, proposal-id: uint, voter: principal }
  { voted: bool, vote-for: bool }
)

;; Revenue distribution tracking
(define-map revenue-pool
  { fraction-id: uint }
  { total-revenue: uint, distributed: uint }
)

;; User profiles and reputation
(define-map user-profiles
  { user: principal }
  {
    sales-completed: uint,
    purchases-completed: uint,
    total-volume: uint,
    reputation-score: uint
  }
)

;; Private offers
(define-map private-offers
  { offer-id: uint }
  {
    nft-contract: principal,
    token-id: uint,
    offerer: principal,
    offer-amount: uint,
    target-seller: principal,
    expiry-block: uint,
    accepted: bool,
    active: bool
  }
)

(define-data-var offer-nonce uint u0)

;; Lazy minting
(define-map lazy-mint-signatures
  { signature-hash: (buff 32) }
  {
    nft-contract: principal,
    token-id: uint,
    creator: principal,
    price: uint,
    royalty-percent: uint,
    minted: bool,
    expiry: uint
  }
)

;; ============================================
;; Read-Only Functions
;; ============================================

(define-read-only (get-listing (listing-id uint))
  (map-get? listings { listing-id: listing-id })
)

(define-read-only (get-auction (auction-id uint))
  (map-get? auctions { auction-id: auction-id })
)

(define-read-only (get-fractional-nft (fraction-id uint))
  (map-get? fractional-nfts { fraction-id: fraction-id })
)

(define-read-only (get-share-balance (fraction-id uint) (holder principal))
  (default-to 
    { shares: u0 }
    (map-get? share-balances { fraction-id: fraction-id, holder: holder })
  )
)

(define-read-only (get-sale-proposal (fraction-id uint) (proposal-id uint))
  (map-get? sale-proposals { fraction-id: fraction-id, proposal-id: proposal-id })
)

(define-read-only (get-user-profile (user principal))
  (default-to
    { sales-completed: u0, purchases-completed: u0, total-volume: u0, reputation-score: u0 }
    (map-get? user-profiles { user: user })
  )
)

(define-read-only (is-nft-listed (nft-contract principal) (token-id uint))
  (is-some (map-get? nft-to-listing { nft-contract: nft-contract, token-id: token-id }))
)

(define-read-only (is-nft-in-auction (nft-contract principal) (token-id uint))
  (is-some (map-get? nft-to-auction { nft-contract: nft-contract, token-id: token-id }))
)

(define-read-only (calculate-platform-fee (price uint))
  (/ (* price platform-fee) u10000)
)

(define-read-only (calculate-royalty (price uint) (royalty-percent uint))
  (/ (* price royalty-percent) u10000)
)

(define-read-only (get-marketplace-status)
  (var-get marketplace-enabled)
)

(define-read-only (get-offer (offer-id uint))
  (map-get? private-offers { offer-id: offer-id })
)

(define-read-only (get-lazy-mint (signature-hash (buff 32)))
  (map-get? lazy-mint-signatures { signature-hash: signature-hash })
)

;; ============================================
;; Fixed-Price Listing Functions
;; ============================================

(define-public (create-listing 
  (nft-contract <nft-trait>)
  (token-id uint)
  (price uint)
  (royalty-percent uint)
  (royalty-recipient principal))
  (let
    (
      (listing-id (+ (var-get listing-nonce) u1))
      (caller tx-sender)
      (nft-contract-principal (contract-of nft-contract))
    )
    ;; Validations
    (asserts! (var-get marketplace-enabled) err-not-authorized)
    (asserts! (> price u0) err-invalid-price)
    (asserts! (<= royalty-percent max-royalty) err-invalid-royalty)
    (asserts! (is-none (map-get? nft-to-listing { nft-contract: nft-contract-principal, token-id: token-id })) 
              err-already-listed)
    (asserts! (is-none (map-get? nft-to-auction { nft-contract: nft-contract-principal, token-id: token-id })) 
              err-already-listed)
    
    ;; Create listing
    (map-set listings
      { listing-id: listing-id }
      {
        nft-contract: nft-contract-principal,
        token-id: token-id,
        seller: caller,
        price: price,
        royalty-percent: royalty-percent,
        royalty-recipient: royalty-recipient,
        active: true,
        listed-at: stacks-block-height
      }
    )
    
    ;; Map NFT to listing
    (map-set nft-to-listing
      { nft-contract: nft-contract-principal, token-id: token-id }
      { listing-id: listing-id }
    )
    
    ;; Increment nonce
    (var-set listing-nonce listing-id)
    
    (ok listing-id)
  )
)

(define-public (buy-listing (listing-id uint) (nft-contract <nft-trait>))
  (let
    (
      (listing (unwrap! (map-get? listings { listing-id: listing-id }) err-listing-not-found))
      (buyer tx-sender)
      (price (get price listing))
      (seller (get seller listing))
      (platform-fee-amount (calculate-platform-fee price))
      (royalty-amount (calculate-royalty price (get royalty-percent listing)))
      (seller-proceeds (- (- price platform-fee-amount) royalty-amount))
      (nft-contract-principal (contract-of nft-contract))
    )
    ;; Validations
    (asserts! (get active listing) err-listing-not-found)
    (asserts! (not (is-eq buyer seller)) err-not-authorized)
    (asserts! (is-eq nft-contract-principal (get nft-contract listing)) err-not-authorized)
    
    ;; Transfer STX payments
    (try! (stx-transfer? platform-fee-amount buyer (var-get platform-treasury)))
    (try! (stx-transfer? royalty-amount buyer (get royalty-recipient listing)))
    (try! (stx-transfer? seller-proceeds buyer seller))
    
    ;; Transfer NFT
    (try! (contract-call? nft-contract transfer (get token-id listing) seller buyer))
    
    ;; Update listing status
    (map-set listings
      { listing-id: listing-id }
      (merge listing { active: false })
    )
    
    ;; Remove NFT mapping
    (map-delete nft-to-listing 
      { nft-contract: (get nft-contract listing), token-id: (get token-id listing) })
    
    ;; Update user profiles
    (update-user-profile seller true false price)
    (update-user-profile buyer false true price)
    
    (ok true)
  )
)

(define-public (cancel-listing (listing-id uint))
  (let
    (
      (listing (unwrap! (map-get? listings { listing-id: listing-id }) err-listing-not-found))
      (caller tx-sender)
    )
    ;; Validations
    (asserts! (is-eq caller (get seller listing)) err-not-authorized)
    (asserts! (get active listing) err-listing-not-found)
    
    ;; Deactivate listing
    (map-set listings
      { listing-id: listing-id }
      (merge listing { active: false })
    )
    
    ;; Remove NFT mapping
    (map-delete nft-to-listing 
      { nft-contract: (get nft-contract listing), token-id: (get token-id listing) })
    
    (ok true)
  )
)

(define-public (update-listing-price (listing-id uint) (new-price uint))
  (let
    (
      (listing (unwrap! (map-get? listings { listing-id: listing-id }) err-listing-not-found))
      (caller tx-sender)
    )
    ;; Validations
    (asserts! (is-eq caller (get seller listing)) err-not-authorized)
    (asserts! (get active listing) err-listing-not-found)
    (asserts! (> new-price u0) err-invalid-price)
    
    ;; Update price
    (map-set listings
      { listing-id: listing-id }
      (merge listing { price: new-price })
    )
    
    (ok true)
  )
)

;; ============================================
;; Auction Functions
;; ============================================

(define-public (create-auction
  (nft-contract <nft-trait>)
  (token-id uint)
  (starting-price uint)
  (duration uint)
  (royalty-percent uint)
  (royalty-recipient principal))
  (let
    (
      (auction-id (+ (var-get auction-nonce) u1))
      (caller tx-sender)
      (end-block (+ stacks-block-height duration))
      (nft-contract-principal (contract-of nft-contract))
    )
    ;; Validations
    (asserts! (var-get marketplace-enabled) err-not-authorized)
    (asserts! (> starting-price u0) err-invalid-price)
    (asserts! (and (>= duration min-auction-duration) (<= duration max-auction-duration)) 
              err-invalid-duration)
    (asserts! (<= royalty-percent max-royalty) err-invalid-royalty)
    (asserts! (is-none (map-get? nft-to-listing { nft-contract: nft-contract-principal, token-id: token-id })) 
              err-already-listed)
    (asserts! (is-none (map-get? nft-to-auction { nft-contract: nft-contract-principal, token-id: token-id })) 
              err-already-listed)
    
    ;; Create auction
    (map-set auctions
      { auction-id: auction-id }
      {
        nft-contract: nft-contract-principal,
        token-id: token-id,
        seller: caller,
        starting-price: starting-price,
        current-bid: u0,
        highest-bidder: none,
        royalty-percent: royalty-percent,
        royalty-recipient: royalty-recipient,
        end-block: end-block,
        active: true,
        created-at: stacks-block-height
      }
    )
    
    ;; Map NFT to auction
    (map-set nft-to-auction
      { nft-contract: nft-contract-principal, token-id: token-id }
      { auction-id: auction-id }
    )
    
    ;; Increment nonce
    (var-set auction-nonce auction-id)
    
    (ok auction-id)
  )
)

(define-public (place-bid (auction-id uint) (bid-amount uint))
  (let
    (
      (auction (unwrap! (map-get? auctions { auction-id: auction-id }) err-auction-not-found))
      (bidder tx-sender)
      (current-bid (get current-bid auction))
      (min-bid (if (is-eq current-bid u0)
                   (get starting-price auction)
                   (+ current-bid (/ (* current-bid min-bid-increment) u10000))))
      (previous-bidder (get highest-bidder auction))
    )
    ;; Validations
    (asserts! (get active auction) err-auction-not-found)
    (asserts! (< stacks-block-height (get end-block auction)) err-auction-ended)
    (asserts! (not (is-eq bidder (get seller auction))) err-not-authorized)
    (asserts! (>= bid-amount min-bid) err-bid-too-low)
    
    ;; Refund previous bidder if exists
    (match previous-bidder
      prev-bidder (try! (as-contract (stx-transfer? current-bid tx-sender prev-bidder)))
      true
    )
    
    ;; Accept new bid (transfer to contract for escrow)
    (try! (stx-transfer? bid-amount bidder (as-contract tx-sender)))
    
    ;; Update auction
    (map-set auctions
      { auction-id: auction-id }
      (merge auction {
        current-bid: bid-amount,
        highest-bidder: (some bidder)
      })
    )
    
    (ok true)
  )
)

(define-public (finalize-auction (auction-id uint) (nft-contract <nft-trait>))
  (let
    (
      (auction (unwrap! (map-get? auctions { auction-id: auction-id }) err-auction-not-found))
      (caller tx-sender)
      (highest-bidder (unwrap! (get highest-bidder auction) err-auction-not-found))
      (final-bid (get current-bid auction))
      (seller (get seller auction))
      (platform-fee-amount (calculate-platform-fee final-bid))
      (royalty-amount (calculate-royalty final-bid (get royalty-percent auction)))
      (seller-proceeds (- (- final-bid platform-fee-amount) royalty-amount))
      (nft-contract-principal (contract-of nft-contract))
    )
    ;; Validations
    (asserts! (get active auction) err-auction-not-found)
    (asserts! (>= stacks-block-height (get end-block auction)) err-auction-active)
    (asserts! (> final-bid u0) err-auction-not-found)
    (asserts! (is-eq nft-contract-principal (get nft-contract auction)) err-not-authorized)
    
    ;; Transfer STX from escrow
    (try! (as-contract (stx-transfer? platform-fee-amount tx-sender (var-get platform-treasury))))
    (try! (as-contract (stx-transfer? royalty-amount tx-sender (get royalty-recipient auction))))
    (try! (as-contract (stx-transfer? seller-proceeds tx-sender seller)))
    
    ;; Transfer NFT to winner
    (try! (contract-call? nft-contract transfer (get token-id auction) seller highest-bidder))
    
    ;; Update auction status
    (map-set auctions
      { auction-id: auction-id }
      (merge auction { active: false })
    )
    
    ;; Remove NFT mapping
    (map-delete nft-to-auction 
      { nft-contract: (get nft-contract auction), token-id: (get token-id auction) })
    
    ;; Update user profiles
    (update-user-profile seller true false final-bid)
    (update-user-profile highest-bidder false true final-bid)
    
    (ok true)
  )
)

(define-public (cancel-auction (auction-id uint))
  (let
    (
      (auction (unwrap! (map-get? auctions { auction-id: auction-id }) err-auction-not-found))
      (caller tx-sender)
      (highest-bidder (get highest-bidder auction))
      (current-bid (get current-bid auction))
    )
    ;; Validations
    (asserts! (is-eq caller (get seller auction)) err-not-authorized)
    (asserts! (get active auction) err-auction-not-found)
    
    ;; Refund highest bidder if exists
    (match highest-bidder
      bidder (try! (as-contract (stx-transfer? current-bid tx-sender bidder)))
      true
    )
    
    ;; Deactivate auction
    (map-set auctions
      { auction-id: auction-id }
      (merge auction { active: false })
    )
    
    ;; Remove NFT mapping
    (map-delete nft-to-auction 
      { nft-contract: (get nft-contract auction), token-id: (get token-id auction) })
    
    (ok true)
  )
)

;; ============================================
;; Fractional NFT Ownership Functions (Novel Feature)
;; ============================================

(define-public (fractionalize-nft
  (nft-contract <nft-trait>)
  (token-id uint)
  (total-shares uint)
  (share-price uint))
  (let
    (
      (fraction-id (+ (var-get fraction-nonce) u1))
      (caller tx-sender)
      (nft-contract-principal (contract-of nft-contract))
    )
    ;; Validations
    (asserts! (> total-shares u0) err-invalid-shares)
    (asserts! (> share-price u0) err-invalid-price)
    (asserts! (is-none (map-get? nft-to-listing { nft-contract: nft-contract-principal, token-id: token-id })) 
              err-already-listed)
    (asserts! (is-none (map-get? nft-to-auction { nft-contract: nft-contract-principal, token-id: token-id })) 
              err-already-listed)
    
    ;; Transfer NFT to contract vault
    (try! (contract-call? nft-contract transfer token-id caller (as-contract tx-sender)))
    
    ;; Create fractional NFT record
    (map-set fractional-nfts
      { fraction-id: fraction-id }
      {
        nft-contract: nft-contract-principal,
        token-id: token-id,
        total-shares: total-shares,
        share-price: share-price,
        vault-holder: caller,
        active: true,
        created-at: stacks-block-height
      }
    )
    
    ;; Allocate all shares to creator initially
    (map-set share-balances
      { fraction-id: fraction-id, holder: caller }
      { shares: total-shares }
    )
    
    ;; Initialize revenue pool
    (map-set revenue-pool
      { fraction-id: fraction-id }
      { total-revenue: u0, distributed: u0 }
    )
    
    ;; Increment nonce
    (var-set fraction-nonce fraction-id)
    
    (ok fraction-id)
  )
)

(define-public (buy-shares (fraction-id uint) (share-amount uint))
  (let
    (
      (fraction (unwrap! (map-get? fractional-nfts { fraction-id: fraction-id }) err-fraction-not-found))
      (buyer tx-sender)
      (seller (get vault-holder fraction))
      (share-price (get share-price fraction))
      (total-cost (* share-amount share-price))
      (seller-shares (get shares (get-share-balance fraction-id seller)))
    )
    ;; Validations
    (asserts! (get active fraction) err-fraction-not-found)
    (asserts! (> share-amount u0) err-invalid-shares)
    (asserts! (>= seller-shares share-amount) err-insufficient-shares)
    
    ;; Transfer STX
    (try! (stx-transfer? total-cost buyer seller))
    
    ;; Update share balances
    (map-set share-balances
      { fraction-id: fraction-id, holder: seller }
      { shares: (- seller-shares share-amount) }
    )
    
    (let ((buyer-shares (get shares (get-share-balance fraction-id buyer))))
      (map-set share-balances
        { fraction-id: fraction-id, holder: buyer }
        { shares: (+ buyer-shares share-amount) }
      )
    )
    
    (ok true)
  )
)

(define-public (propose-sale (fraction-id uint) (sale-price uint) (proposal-id uint) (voting-duration uint))
  (let
    (
      (fraction (unwrap! (map-get? fractional-nfts { fraction-id: fraction-id }) err-fraction-not-found))
      (proposer tx-sender)
      (proposer-shares (get shares (get-share-balance fraction-id proposer)))
      (voting-ends (+ stacks-block-height voting-duration))
    )
    ;; Validations
    (asserts! (get active fraction) err-fraction-not-found)
    (asserts! (> proposer-shares u0) err-insufficient-shares)
    (asserts! (> sale-price u0) err-invalid-price)
    (asserts! (is-none (map-get? sale-proposals { fraction-id: fraction-id, proposal-id: proposal-id }))
              err-already-listed)
    
    ;; Create proposal
    (map-set sale-proposals
      { fraction-id: fraction-id, proposal-id: proposal-id }
      {
        proposer: proposer,
        sale-price: sale-price,
        votes-for: u0,
        votes-against: u0,
        voting-ends: voting-ends,
        executed: false
      }
    )
    
    (ok true)
  )
)

(define-public (vote-on-proposal (fraction-id uint) (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? sale-proposals { fraction-id: fraction-id, proposal-id: proposal-id })
                         err-auction-not-found))
      (voter tx-sender)
      (voter-shares (get shares (get-share-balance fraction-id voter)))
      (has-voted (default-to false 
                    (get voted (map-get? user-votes 
                      { fraction-id: fraction-id, proposal-id: proposal-id, voter: voter }))))
    )
    ;; Validations
    (asserts! (> voter-shares u0) err-insufficient-shares)
    (asserts! (not has-voted) err-not-authorized)
    (asserts! (< stacks-block-height (get voting-ends proposal)) err-auction-ended)
    
    ;; Record vote
    (map-set user-votes
      { fraction-id: fraction-id, proposal-id: proposal-id, voter: voter }
      { voted: true, vote-for: vote-for }
    )
    
    ;; Update proposal votes
    (map-set sale-proposals
      { fraction-id: fraction-id, proposal-id: proposal-id }
      (merge proposal {
        votes-for: (if vote-for (+ (get votes-for proposal) voter-shares) (get votes-for proposal)),
        votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) voter-shares))
      })
    )
    
    (ok true)
  )
)

(define-public (execute-fractional-sale (fraction-id uint) (proposal-id uint) (buyer principal) (nft-contract <nft-trait>))
  (let
    (
      (fraction (unwrap! (map-get? fractional-nfts { fraction-id: fraction-id }) err-fraction-not-found))
      (proposal (unwrap! (map-get? sale-proposals { fraction-id: fraction-id, proposal-id: proposal-id })
                         err-auction-not-found))
      (total-shares (get total-shares fraction))
      (votes-for (get votes-for proposal))
      (sale-price (get sale-price proposal))
      (nft-contract-principal (contract-of nft-contract))
    )
    ;; Validations
    (asserts! (get active fraction) err-fraction-not-found)
    (asserts! (not (get executed proposal)) err-not-authorized)
    (asserts! (>= stacks-block-height (get voting-ends proposal)) err-auction-active)
    (asserts! (> votes-for (/ total-shares u2)) err-sale-not-approved) ;; More than 50% approval
    (asserts! (is-eq nft-contract-principal (get nft-contract fraction)) err-not-authorized)
    
    ;; Transfer payment from buyer
    (try! (stx-transfer? sale-price buyer (as-contract tx-sender)))
    
    ;; Transfer NFT to buyer
    (try! (as-contract (contract-call? nft-contract transfer (get token-id fraction) tx-sender buyer)))
    
    ;; Mark proposal as executed
    (map-set sale-proposals
      { fraction-id: fraction-id, proposal-id: proposal-id }
      (merge proposal { executed: true })
    )
    
    ;; Deactivate fraction
    (map-set fractional-nfts
      { fraction-id: fraction-id }
      (merge fraction { active: false })
    )
    
    ;; Add revenue to pool for distribution
    (map-set revenue-pool
      { fraction-id: fraction-id }
      { total-revenue: sale-price, distributed: u0 }
    )
    
    (ok true)
  )
)

(define-public (claim-fractional-proceeds (fraction-id uint))
  (let
    (
      (fraction (unwrap! (map-get? fractional-nfts { fraction-id: fraction-id }) err-fraction-not-found))
      (claimer tx-sender)
      (claimer-shares (get shares (get-share-balance fraction-id claimer)))
      (pool (unwrap! (map-get? revenue-pool { fraction-id: fraction-id }) err-fraction-not-found))
      (total-revenue (get total-revenue pool))
      (total-shares (get total-shares fraction))
      (claimer-proceeds (/ (* total-revenue claimer-shares) total-shares))
    )
    ;; Validations
    (asserts! (> claimer-shares u0) err-insufficient-shares)
    (asserts! (> total-revenue u0) err-fraction-not-found)
    (asserts! (not (get active fraction)) err-still-fractionalized)
    
    ;; Transfer proceeds
    (try! (as-contract (stx-transfer? claimer-proceeds tx-sender claimer)))
    
    ;; Zero out user's shares
    (map-set share-balances
      { fraction-id: fraction-id, holder: claimer }
      { shares: u0 }
    )
    
    ;; Update distributed amount
    (map-set revenue-pool
      { fraction-id: fraction-id }
      (merge pool { distributed: (+ (get distributed pool) claimer-proceeds) })
    )
    
    (ok claimer-proceeds)
  )
)

;; ============================================
;; Offer System (Private Sales)
;; ============================================

(define-public (make-offer
  (nft-contract <nft-trait>)
  (token-id uint)
  (offer-amount uint)
  (target-seller principal)
  (duration uint))
  (let
    (
      (offer-id (+ (var-get offer-nonce) u1))
      (offerer tx-sender)
      (expiry-block (+ stacks-block-height duration))
      (nft-contract-principal (contract-of nft-contract))
    )
    (asserts! (> offer-amount u0) err-invalid-price)
    (asserts! (not (is-eq offerer target-seller)) err-not-authorized)
    
    ;; Lock offer amount in escrow
    (try! (stx-transfer? offer-amount offerer (as-contract tx-sender)))
    
    ;; Create offer
    (map-set private-offers
      { offer-id: offer-id }
      {
        nft-contract: nft-contract-principal,
        token-id: token-id,
        offerer: offerer,
        offer-amount: offer-amount,
        target-seller: target-seller,
        expiry-block: expiry-block,
        accepted: false,
        active: true
      }
    )
    
    (var-set offer-nonce offer-id)
    (ok offer-id)
  )
)

(define-public (accept-offer (offer-id uint) (nft-contract <nft-trait>))
  (let
    (
      (offer (unwrap! (map-get? private-offers { offer-id: offer-id }) err-listing-not-found))
      (seller tx-sender)
      (offerer (get offerer offer))
      (offer-amount (get offer-amount offer))
      (platform-fee-amount (calculate-platform-fee offer-amount))
      (seller-proceeds (- offer-amount platform-fee-amount))
      (nft-contract-principal (contract-of nft-contract))
    )
    ;; Validations
    (asserts! (is-eq seller (get target-seller offer)) err-not-authorized)
    (asserts! (get active offer) err-listing-not-found)
    (asserts! (< stacks-block-height (get expiry-block offer)) err-auction-ended)
    (asserts! (is-eq nft-contract-principal (get nft-contract offer)) err-not-authorized)
    
    ;; Transfer funds from escrow
    (try! (as-contract (stx-transfer? platform-fee-amount tx-sender (var-get platform-treasury))))
    (try! (as-contract (stx-transfer? seller-proceeds tx-sender seller)))
    
    ;; Transfer NFT
    (try! (contract-call? nft-contract transfer (get token-id offer) seller offerer))
    
    ;; Update offer
    (map-set private-offers
      { offer-id: offer-id }
      (merge offer { accepted: true, active: false })
    )
    
    ;; Update profiles
    (update-user-profile seller true false offer-amount)
    (update-user-profile offerer false true offer-amount)
    
    (ok true)
  )
)

(define-public (cancel-offer (offer-id uint))
  (let
    (
      (offer (unwrap! (map-get? private-offers { offer-id: offer-id }) err-listing-not-found))
      (offerer (get offerer offer))
      (offer-amount (get offer-amount offer))
    )
    (asserts! (is-eq tx-sender offerer) err-not-authorized)
    (asserts! (get active offer) err-listing-not-found)
    
    ;; Refund offer amount
    (try! (as-contract (stx-transfer? offer-amount tx-sender offerer)))
    
    ;; Deactivate offer
    (map-set private-offers
      { offer-id: offer-id }
      (merge offer { active: false })
    )
    
    (ok true)
  )
)

;; ============================================
;; Lazy Minting Support
;; ============================================

(define-public (register-lazy-mint
  (signature-hash (buff 32))
  (nft-contract <nft-trait>)
  (token-id uint)
  (price uint)
  (royalty-percent uint)
  (expiry uint))
  (let
    (
      (creator tx-sender)
      (nft-contract-principal (contract-of nft-contract))
    )
    (asserts! (<= royalty-percent max-royalty) err-invalid-royalty)
    (asserts! (> price u0) err-invalid-price)
    (asserts! (is-none (map-get? lazy-mint-signatures { signature-hash: signature-hash })) 
              err-already-listed)
    
    (map-set lazy-mint-signatures
      { signature-hash: signature-hash }
      {
        nft-contract: nft-contract-principal,
        token-id: token-id,
        creator: creator,
        price: price,
        royalty-percent: royalty-percent,
        minted: false,
        expiry: expiry
      }
    )
    (ok true)
  )
)

(define-public (claim-lazy-mint (signature-hash (buff 32)))
  (let
    (
      (mint-data (unwrap! (map-get? lazy-mint-signatures { signature-hash: signature-hash }) 
                          err-listing-not-found))
      (buyer tx-sender)
      (creator (get creator mint-data))
      (price (get price mint-data))
      (platform-fee-amount (calculate-platform-fee price))
      (creator-proceeds (- price platform-fee-amount))
    )
    (asserts! (not (get minted mint-data)) err-already-listed)
    (asserts! (< stacks-block-height (get expiry mint-data)) err-auction-ended)
    
    ;; Transfer payment
    (try! (stx-transfer? platform-fee-amount buyer (var-get platform-treasury)))
    (try! (stx-transfer? creator-proceeds buyer creator))
    
    ;; Mark as minted
    (map-set lazy-mint-signatures
      { signature-hash: signature-hash }
      (merge mint-data { minted: true })
    )
    
    (update-user-profile creator true false price)
    (update-user-profile buyer false true price)
    
    (ok true)
  )
)

;; ============================================
;; Revenue Sharing for Fractional NFTs
;; ============================================

(define-public (distribute-external-revenue (fraction-id uint) (revenue-amount uint))
  (let
    (
      (fraction (unwrap! (map-get? fractional-nfts { fraction-id: fraction-id }) err-fraction-not-found))
      (pool (unwrap! (map-get? revenue-pool { fraction-id: fraction-id }) err-fraction-not-found))
    )
    (asserts! (get active fraction) err-fraction-not-found)
    
    ;; Accept revenue into contract
    (try! (stx-transfer? revenue-amount tx-sender (as-contract tx-sender)))
    
    ;; Update revenue pool
    (map-set revenue-pool
      { fraction-id: fraction-id }
      (merge pool { total-revenue: (+ (get total-revenue pool) revenue-amount) })
    )
    
    (ok true)
  )
)

(define-public (claim-share-revenue (fraction-id uint))
  (let
    (
      (fraction (unwrap! (map-get? fractional-nfts { fraction-id: fraction-id }) err-fraction-not-found))
      (claimer tx-sender)
      (claimer-shares (get shares (get-share-balance fraction-id claimer)))
      (pool (unwrap! (map-get? revenue-pool { fraction-id: fraction-id }) err-fraction-not-found))
      (total-revenue (get total-revenue pool))
      (total-shares (get total-shares fraction))
      (claimable-amount (/ (* total-revenue claimer-shares) total-shares))
    )
    (asserts! (get active fraction) err-fraction-not-found)
    (asserts! (> claimer-shares u0) err-insufficient-shares)
    (asserts! (> claimable-amount u0) err-invalid-price)
    
    ;; Transfer claimable revenue
    (try! (as-contract (stx-transfer? claimable-amount tx-sender claimer)))
    
    ;; Update distributed amount
    (map-set revenue-pool
      { fraction-id: fraction-id }
      (merge pool { distributed: (+ (get distributed pool) claimable-amount) })
    )
    
    (ok claimable-amount)
  )
)

;; ============================================
;; Helper Functions
;; ============================================

(define-private (update-user-profile (user principal) (is-sale bool) (is-purchase bool) (amount uint))
  (let
    (
      (profile (get-user-profile user))
      (new-sales (if is-sale (+ (get sales-completed profile) u1) (get sales-completed profile)))
      (new-purchases (if is-purchase (+ (get purchases-completed profile) u1) (get purchases-completed profile)))
      (new-volume (+ (get total-volume profile) amount))
      (new-reputation (+ (get reputation-score profile) u10))
    )
    (map-set user-profiles
      { user: user }
      {
        sales-completed: new-sales,
        purchases-completed: new-purchases,
        total-volume: new-volume,
        reputation-score: new-reputation
      }
    )
  )
)

;; ============================================
;; Admin Functions
;; ============================================

(define-public (set-platform-treasury (new-treasury principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-treasury new-treasury)
    (ok true)
  )
)

(define-public (toggle-marketplace)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set marketplace-enabled (not (var-get marketplace-enabled)))
    (ok true)
  )
)

(define-public (emergency-withdraw (auction-id uint))
  (let
    (
      (auction (unwrap! (map-get? auctions { auction-id: auction-id }) err-auction-not-found))
      (highest-bidder (get highest-bidder auction))
      (current-bid (get current-bid auction))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get marketplace-enabled)) err-not-authorized)
    
    ;; Refund in emergency situations
    (match highest-bidder
      bidder (try! (as-contract (stx-transfer? current-bid tx-sender bidder)))
      true
    )
    
    (ok true)
  )
)

;; ============================================
;; Analytics and Statistics
;; ============================================

(define-read-only (get-marketplace-stats)
  {
    total-listings: (var-get listing-nonce),
    total-auctions: (var-get auction-nonce),
    total-fractions: (var-get fraction-nonce),
    total-offers: (var-get offer-nonce),
    platform-fee-bps: platform-fee,
    marketplace-enabled: (var-get marketplace-enabled)
  }
)

(define-read-only (calculate-share-value (fraction-id uint) (share-amount uint))
  (match (map-get? fractional-nfts { fraction-id: fraction-id })
    fraction-data (* share-amount (get share-price fraction-data))
    u0
  )
)

(define-read-only (get-user-share-percentage (fraction-id uint) (user principal))
  (match (map-get? fractional-nfts { fraction-id: fraction-id })
    fraction-data
      (let
        (
          (user-shares (get shares (get-share-balance fraction-id user)))
          (total-shares (get total-shares fraction-data))
        )
        (if (> total-shares u0)
          (/ (* user-shares u10000) total-shares)
          u0
        )
      )
    u0
  )
)