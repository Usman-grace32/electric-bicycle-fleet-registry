;; title: electric_bicycle_fleet_registry
;; version: 1.0.0
;; summary: Smart contract for Electric Bicycle Fleet Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-STATE u422)
(define-constant ERR-DUPLICATE-BIKE u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-data-var total-bikes uint u0)
(define-data-var fleet-manager principal tx-sender)

(define-map bicycles
  { bike-id: uint }
  {
    owner: principal,
    model: (string-ascii 50),
    battery-level: uint,
    status: (string-ascii 20),
    registered-at: uint,
    last-maintenance: uint
  }
)

(define-map bike-locations
  { bike-id: uint }
  {
    latitude: int,
    longitude: int,
    updated-at: uint
  }
)

(define-map user-bikes
  { user: principal }
  { bike-count: uint }
)

(define-public (register-bicycle (bike-id uint) (model (string-ascii 50)) (initial-battery uint))
  (let ((existing (map-get? bicycles { bike-id: bike-id })))
    (if (is-some existing)
      (err ERR-DUPLICATE-BIKE)
      (begin
        (map-set bicycles
          { bike-id: bike-id }
          {
            owner: tx-sender,
            model: model,
            battery-level: initial-battery,
            status: "available",
            registered-at: burn-block-height,
            last-maintenance: burn-block-height
          }
        )
        (map-set user-bikes
          { user: tx-sender }
          { bike-count: (+ (get-user-bike-count tx-sender) u1) }
        )
        (var-set total-bikes (+ (var-get total-bikes) u1))
        (ok bike-id)
      )
    )
  )
)

(define-public (update-bike-location (bike-id uint) (lat int) (lon int))
  (let ((bike (map-get? bicycles { bike-id: bike-id })))
    (if (is-none bike)
      (err ERR-NOT-FOUND)
      (if (is-eq (get owner (unwrap-panic bike)) tx-sender)
        (begin
          (map-set bike-locations
            { bike-id: bike-id }
            { latitude: lat, longitude: lon, updated-at: burn-block-height }
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-public (update-battery-level (bike-id uint) (new-level uint))
  (let ((bike (map-get? bicycles { bike-id: bike-id })))
    (if (is-none bike)
      (err ERR-NOT-FOUND)
      (let ((bike-data (unwrap-panic bike)))
        (map-set bicycles
          { bike-id: bike-id }
          (merge bike-data { battery-level: new-level })
        )
        (ok new-level)
      )
    )
  )
)

(define-public (change-bike-status (bike-id uint) (new-status (string-ascii 20)))
  (let ((bike (map-get? bicycles { bike-id: bike-id })))
    (if (is-none bike)
      (err ERR-NOT-FOUND)
      (if (is-eq (get owner (unwrap-panic bike)) tx-sender)
        (let ((bike-data (unwrap-panic bike)))
          (map-set bicycles
            { bike-id: bike-id }
            (merge bike-data { status: new-status })
          )
          (ok new-status)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-public (schedule-maintenance (bike-id uint))
  (let ((bike (map-get? bicycles { bike-id: bike-id })))
    (if (is-none bike)
      (err ERR-NOT-FOUND)
      (let ((bike-data (unwrap-panic bike)))
        (map-set bicycles
          { bike-id: bike-id }
          (merge bike-data { last-maintenance: burn-block-height, status: "maintenance" })
        )
        (ok burn-block-height)
      )
    )
  )
)

(define-read-only (get-bicycle (bike-id uint))
  (map-get? bicycles { bike-id: bike-id })
)

(define-read-only (get-bike-location (bike-id uint))
  (map-get? bike-locations { bike-id: bike-id })
)

(define-read-only (get-user-bike-count (user principal))
  (default-to u0 (get bike-count (map-get? user-bikes { user: user })))
)
