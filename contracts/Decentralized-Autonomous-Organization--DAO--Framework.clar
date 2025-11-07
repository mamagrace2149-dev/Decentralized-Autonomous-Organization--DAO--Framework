(define-data-var initialized bool false)
(define-data-var governor principal 'SP000000000000000000002Q6VF78)
(define-data-var member-count uint u0)
(define-data-var next-proposal-id uint u1)
(define-data-var voting-period uint u144)
(define-data-var quorum uint u1)

(define-constant ERR-ALREADY-INITIALIZED u101)
(define-constant ERR-NOT-GOVERNOR u102)
(define-constant ERR-ALREADY-MEMBER u103)
(define-constant ERR-NOT-MEMBER u104)
(define-constant ERR-NOT-FOUND u105)
(define-constant ERR-ALREADY-VOTED u106)
(define-constant ERR-NOT-OPEN u107)
(define-constant ERR-TOO-EARLY u108)
(define-constant ERR-CANCELED u109)
(define-constant ERR-EXECUTED u110)

(define-map members {account: principal} {active: bool})
(define-map proposals {id: uint} {proposer: principal, title: (string-utf8 80), details: (string-utf8 200), start: uint, end: uint, for-count: uint, against-count: uint, executed: bool, canceled: bool})
(define-map votes {id: uint, voter: principal} {choice: bool})

(define-read-only (get-initialized) (var-get initialized))
(define-read-only (get-governor) (var-get governor))
(define-read-only (get-member-count) (var-get member-count))
(define-read-only (get-next-proposal-id) (var-get next-proposal-id))
(define-read-only (get-voting-period) (var-get voting-period))
(define-read-only (get-quorum) (var-get quorum))
(define-read-only (current-height) stacks-block-height)

(define-read-only (is-governor (who principal)) (is-eq who (var-get governor)))

(define-read-only (is-member (who principal))
  (match (map-get? members {account: who}) m (get active m) false)
)

(define-read-only (proposal-exists (id uint))
  (is-some (map-get? proposals {id: id}))
)

(define-read-only (proposal-open (id uint))
  (match (map-get? proposals {id: id})
    p (let ((h stacks-block-height))
         (and (not (get canceled p))
              (not (get executed p))
              (<= (get start p) h)
              (<= h (get end p))))
    false))

(define-read-only (get-proposal (id uint)) (map-get? proposals {id: id}))

(define-read-only (get-vote (id uint) (who principal)) (map-get? votes {id: id, voter: who}))

(define-read-only (get-params) {voting-period: (var-get voting-period), quorum: (var-get quorum)})

(define-public (initialize (gov principal))
  (if (var-get initialized)
      (err ERR-ALREADY-INITIALIZED)
      (begin
        (var-set governor gov)
        (var-set initialized true)
        (ok true))))

(define-public (register)
  (match (map-get? members {account: tx-sender})
    m (if (get active m)
           (err ERR-ALREADY-MEMBER)
           (begin
             (map-set members {account: tx-sender} {active: true})
             (var-set member-count (+ (var-get member-count) u1))
             (ok true)))
    (begin
      (map-insert members {account: tx-sender} {active: true})
      (var-set member-count (+ (var-get member-count) u1))
      (ok true))))

(define-public (leave)
  (match (map-get? members {account: tx-sender})
    m (if (get active m)
           (begin
             (map-set members {account: tx-sender} {active: false})
             (if (> (var-get member-count) u0)
                 (var-set member-count (- (var-get member-count) u1))
                 (var-set member-count u0))
             (ok true))
           (err ERR-NOT-MEMBER))
    (err ERR-NOT-MEMBER)))

(define-public (propose (title (string-utf8 80)) (details (string-utf8 200)))
  (let ((is-gov (is-governor tx-sender)) (is-mem (is-member tx-sender)))
    (if (not (or is-gov is-mem))
        (err ERR-NOT-MEMBER)
        (let ((id (var-get next-proposal-id))
              (start stacks-block-height)
              (end (+ stacks-block-height (var-get voting-period))))
          (map-insert proposals {id: id}
            {proposer: tx-sender,
             title: title,
             details: details,
             start: start,
             end: end,
             for-count: u0,
             against-count: u0,
             executed: false,
             canceled: false})
          (var-set next-proposal-id (+ id u1))
          (ok id)))))

(define-public (vote (id uint) (support bool))
  (if (not (is-member tx-sender))
      (err ERR-NOT-MEMBER)
      (let ((p (unwrap! (map-get? proposals {id: id}) (err ERR-NOT-FOUND))))
        (if (get canceled p)
            (err ERR-CANCELED)
            (if (get executed p)
                (err ERR-EXECUTED)
                (let ((h stacks-block-height))
                  (if (or (< h (get start p)) (> h (get end p)))
                      (err ERR-NOT-OPEN)
                      (match (map-get? votes {id: id, voter: tx-sender})
                        v (err ERR-ALREADY-VOTED)
                        (begin
                          (map-insert votes {id: id, voter: tx-sender} {choice: support})
                          (let ((fc (get for-count p)) (ac (get against-count p)))
                            (if support
                                (map-set proposals {id: id}
                                  {proposer: (get proposer p),
                                   title: (get title p),
                                   details: (get details p),
                                   start: (get start p),
                                   end: (get end p),
                                   for-count: (+ fc u1),
                                   against-count: ac,
                                   executed: (get executed p),
                                   canceled: (get canceled p)})
                                (map-set proposals {id: id}
                                  {proposer: (get proposer p),
                                   title: (get title p),
                                   details: (get details p),
                                   start: (get start p),
                                   end: (get end p),
                                   for-count: fc,
                                   against-count: (+ ac u1),
                                   executed: (get executed p),
                                   canceled: (get canceled p)})))
                          (ok true))))))))))

(define-public (cancel-proposal (id uint))
  (let ((p (unwrap! (map-get? proposals {id: id}) (err ERR-NOT-FOUND))))
    (if (or (not (or (is-eq tx-sender (get proposer p)) (is-governor tx-sender))) (get executed p))
        (err ERR-NOT-OPEN)
        (begin
          (map-set proposals {id: id}
            {proposer: (get proposer p),
             title: (get title p),
             details: (get details p),
             start: (get start p),
             end: (get end p),
             for-count: (get for-count p),
             against-count: (get against-count p),
             executed: (get executed p),
             canceled: true})
          (ok true)))))

(define-public (finalize (id uint))
  (let ((p (unwrap! (map-get? proposals {id: id}) (err ERR-NOT-FOUND))))
    (if (get canceled p)
        (err ERR-CANCELED)
        (if (get executed p)
            (err ERR-EXECUTED)
            (let ((h stacks-block-height))
              (if (<= h (get end p))
                  (err ERR-TOO-EARLY)
                  (let ((total (+ (get for-count p) (get against-count p)))
                        (q (var-get quorum)))
                    (if (< total q)
                        (begin
                          (map-set proposals {id: id}
                            {proposer: (get proposer p),
                             title: (get title p),
                             details: (get details p),
                             start: (get start p),
                             end: (get end p),
                             for-count: (get for-count p),
                             against-count: (get against-count p),
                             executed: true,
                             canceled: (get canceled p)})
                          (ok false))
                        (let ((passed (> (get for-count p) (get against-count p))))
                          (map-set proposals {id: id}
                            {proposer: (get proposer p),
                             title: (get title p),
                             details: (get details p),
                             start: (get start p),
                             end: (get end p),
                             for-count: (get for-count p),
                             against-count: (get against-count p),
                             executed: true,
                             canceled: (get canceled p)})
                          (ok passed))))))))))

(define-public (set-params (new-period uint) (new-quorum uint))
  (if (not (is-governor tx-sender))
      (err ERR-NOT-GOVERNOR)
      (begin
        (var-set voting-period new-period)
        (var-set quorum new-quorum)
        (ok true))))

(define-read-only (can-vote (id uint) (who principal))
  (and (is-member who) (proposal-open id)))

(define-read-only (proposal-status (id uint))
  (match (map-get? proposals {id: id})
    p (let ((h stacks-block-height))
         (some {open: (and (not (get canceled p)) (not (get executed p)) (<= (get start p) h) (<= h (get end p))),
                executed: (get executed p),
                canceled: (get canceled p),
                start: (get start p),
                end: (get end p),
                for-count: (get for-count p),
                against-count: (get against-count p)}))
    none))
