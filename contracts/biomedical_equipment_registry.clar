;; title: biomedical_equipment_registry
;; version: 1.0.0
;; summary: Smart contract for Biomedical Equipment Registry

(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INVALID-STATUS (err u400))

(define-data-var contract-owner principal tx-sender)
(define-data-var next-equipment-id uint u1)

(define-map equipment
  { id: uint }
  {
    name: (string-ascii 100),
    manufacturer: (string-ascii 100),
    serial-number: (string-ascii 50),
    equipment-type: (string-ascii 50),
    location: (string-ascii 100),
    status: (string-ascii 20),
    purchase-date: uint,
    last-maintenance: uint,
    owner: principal
  }
)

(define-map maintenance-records
  { equipment-id: uint, record-index: uint }
  {
    maintenance-date: uint,
    technician: principal,
    description: (string-ascii 200),
    cost: uint
  }
)

(define-map equipment-maintenance-count
  { equipment-id: uint }
  { count: uint }
)

(define-public (register-equipment (name (string-ascii 100)) (manufacturer (string-ascii 100)) (serial-number (string-ascii 50)) (equipment-type (string-ascii 50)) (location (string-ascii 100)))
  (let ((equipment-id (var-get next-equipment-id)))
    (map-set equipment
      { id: equipment-id }
      {
        name: name,
        manufacturer: manufacturer,
        serial-number: serial-number,
        equipment-type: equipment-type,
        location: location,
        status: "active",
        purchase-date: burn-block-height,
        last-maintenance: burn-block-height,
        owner: tx-sender
      }
    )
    (map-set equipment-maintenance-count { equipment-id: equipment-id } { count: u0 })
    (var-set next-equipment-id (+ equipment-id u1))
    (ok equipment-id)
  )
)

(define-public (update-equipment-status (equipment-id uint) (new-status (string-ascii 20)))
  (let ((equipment-data (map-get? equipment { id: equipment-id })))
    (match equipment-data
      equipment-entry
      (if (is-eq (get owner equipment-entry) tx-sender)
        (begin
          (map-set equipment { id: equipment-id } (merge equipment-entry { status: new-status }))
          (ok true)
        )
        ERR-UNAUTHORIZED
      )
      ERR-NOT-FOUND
    )
  )
)

(define-public (record-maintenance (equipment-id uint) (description (string-ascii 200)) (cost uint))
  (let (
    (equipment-data (map-get? equipment { id: equipment-id }))
    (maint-count (map-get? equipment-maintenance-count { equipment-id: equipment-id }))
  )
    (match equipment-data
      equipment-entry
      (if (is-eq (get owner equipment-entry) tx-sender)
        (match maint-count
          count-data
          (let ((new-index (get count count-data)))
            (map-set maintenance-records
              { equipment-id: equipment-id, record-index: new-index }
              {
                maintenance-date: burn-block-height,
                technician: tx-sender,
                description: description,
                cost: cost
              }
            )
            (map-set equipment-maintenance-count
              { equipment-id: equipment-id }
              { count: (+ new-index u1) }
            )
            (map-set equipment
              { id: equipment-id }
              (merge equipment-entry { last-maintenance: burn-block-height })
            )
            (ok new-index)
          )
          ERR-NOT-FOUND
        )
        ERR-UNAUTHORIZED
      )
      ERR-NOT-FOUND
    )
  )
)

(define-public (transfer-equipment (equipment-id uint) (new-owner principal))
  (let ((equipment-data (map-get? equipment { id: equipment-id })))
    (match equipment-data
      equipment-entry
      (if (is-eq (get owner equipment-entry) tx-sender)
        (begin
          (map-set equipment { id: equipment-id } (merge equipment-entry { owner: new-owner }))
          (ok true)
        )
        ERR-UNAUTHORIZED
      )
      ERR-NOT-FOUND
    )
  )
)

(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment { id: equipment-id })
)

(define-read-only (get-maintenance-history (equipment-id uint) (record-index uint))
  (map-get? maintenance-records { equipment-id: equipment-id, record-index: record-index })
)

(define-read-only (get-equipment-maintenance-count (equipment-id uint))
  (map-get? equipment-maintenance-count { equipment-id: equipment-id })
)
