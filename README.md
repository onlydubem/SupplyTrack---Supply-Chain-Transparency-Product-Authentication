# SupplyTrack - Supply Chain Transparency & Product Authentication

A blockchain-based supply chain tracking system that provides end-to-end visibility, product authentication, and quality assurance through immutable records.

## Overview

SupplyTrack enables manufacturers, distributors, retailers, and consumers to track products throughout their entire lifecycle—from manufacturing to delivery—with complete transparency and authenticity verification. Every checkpoint, custody transfer, and quality event is permanently recorded on the blockchain.

## Features

### Core Functionality
- **Product Registration**: Register products with batch numbers and expiry dates
- **Checkpoint Tracking**: Record every location and handler in the supply chain
- **Custody Management**: Transfer product ownership with full audit trail
- **Temperature Monitoring**: Optional temperature logging for sensitive goods
- **Quality Control**: Report and track quality issues
- **Product Verification**: Official authentication by contract owner
- **Product Recall**: Manufacturer-initiated recall system
- **Certification**: Official product certifications and compliance records
- **Expiry Tracking**: Automatic expiration status checking

### Key Features
- ✅ Immutable product provenance from origin to consumer
- ✅ Real-time location and status tracking
- ✅ Temperature logging for cold chain compliance
- ✅ Multi-party supply chain collaboration
- ✅ Anti-counterfeiting through blockchain verification
- ✅ Quality issue documentation and traceability
- ✅ Regulatory compliance support
- ✅ Product recall capability

## Contract Architecture

### Data Structures

#### Products
Core product registration and tracking:
- Manufacturer principal
- Product name and batch number
- Manufacture and expiry dates
- Current holder (custody tracking)
- Status (manufactured, in-transit, delivered, recalled)
- Verification flag for authenticity
- Creation timestamp

#### Checkpoints
Supply chain event records:
- Associated product ID
- Geographic location
- Handler principal (who recorded checkpoint)
- Checkpoint type (shipment, arrival, inspection, quality-issue, certification)
- Optional temperature reading (for cold chain)
- Notes (up to 256 characters)
- Timestamp

#### Product Checkpoints
Links products to their checkpoint history:
- Maps product ID to list of checkpoint IDs (max 20)
- Maintains chronological order
- Enables complete journey reconstruction

## Public Functions

### Product Management

#### `register-product`
```clarity
(register-product
  (product-name (string-ascii 128))
  (batch-number (string-ascii 64))
  (manufacture-date uint)
  (expiry-date uint))
```
Register a new product in the system. Typically called by manufacturers.

**Parameters**:
- `product-name`: Product identifier (e.g., "Organic Fair Trade Coffee - Colombian")
- `batch-number`: Manufacturing batch identifier (e.g., "LOT-2024-03-1547")
- `manufacture-date`: Block height when manufactured
- `expiry-date`: Block height when product expires

**Initial State**:
- Status: "manufactured"
- Current holder: Manufacturer (tx-sender)
- Verified: false

**Returns**: `(ok product-id)`

#### `verify-product`
```clarity
(verify-product (product-id uint))
```
Verify product authenticity. **Owner-only function.** Verified products are confirmed as legitimate, not counterfeit.

**Returns**: `(ok true)`

#### `update-product-status`
```clarity
(update-product-status
  (product-id uint)
  (new-status (string-ascii 32)))
```
Update product status. Only current holder can update.

**Common Status Values**: "manufactured", "in-transit", "delivered", "recalled", "inspected", "stored", "damaged"

**Returns**: `(ok true)`

### Supply Chain Tracking

#### `add-checkpoint`
```clarity
(add-checkpoint
  (product-id uint)
  (location (string-ascii 128))
  (checkpoint-type (string-ascii 32))
  (temperature (optional uint))
  (notes (string-ascii 256)))
```
Record a checkpoint in the product's journey. Anyone can add checkpoints to track supply chain events.

**Checkpoint Types**:
- `"shipment"`: Product shipped from location
- `"arrival"`: Product arrived at location
- `"inspection"`: Quality or customs inspection
- `"storage"`: Warehousing or storage event
- `"quality-issue"`: Problem detected
- `"certification"`: Official certification granted

**Temperature**: Optional temperature in specified units (e.g., Celsius * 10 for precision)

**Example**:
```clarity
(add-checkpoint u1 "Singapore Port Terminal 3" "arrival" (some u250) "Cold chain maintained")
```

**Returns**: `(ok checkpoint-id)`

#### `transfer-custody`
```clarity
(transfer-custody
  (product-id uint)
  (new-holder principal))
```
Transfer product custody to another party. Only current holder can transfer.

**Effects**:
- Updates current holder
- Sets status to "in-transit"
- Records custody change event

**Returns**: `(ok true)`

#### `mark-delivered`
```clarity
(mark-delivered (product-id uint))
```
Mark product as delivered. Only current holder can mark delivery.

**Effects**:
- Sets status to "delivered"
- Records delivery event

**Returns**: `(ok true)`

### Quality Management

#### `report-quality-issue`
```clarity
(report-quality-issue
  (product-id uint)
  (issue-description (string-ascii 256)))
```
Report a quality problem with a product. Anyone can report issues.

**Creates checkpoint** with:
- Type: "quality-issue"
- Location: "Quality Control"
- Notes: Issue description

**Use Cases**:
- Damaged packaging discovered
- Temperature excursion detected
- Contamination suspected
- Product defect identified

**Returns**: `(ok checkpoint-id)`

#### `recall-product`
```clarity
(recall-product
  (product-id uint)
  (reason (string-ascii 256)))
```
Initiate product recall. Only manufacturer can recall their products.

**Effects**:
- Sets status to "recalled"
- Records recall reason
- Enables downstream parties to identify recalled products

**Returns**: `(ok true)`

### Certification & Compliance

#### `certify-product`
```clarity
(certify-product
  (product-id uint)
  (certification (string-ascii 64)))
```
Add official certification to product. **Owner-only function.**

**Certification Types**:
- "FDA-Approved"
- "Organic-USDA"
- "Fair-Trade-Certified"
- "ISO-9001"
- "Kosher-Certified"
- "Halal-Certified"

**Creates checkpoint** with certification details.

**Returns**: `(ok checkpoint-id)`

## Read-Only Functions

### `get-product`
```clarity
(get-product (product-id uint))
```
Retrieve complete product information including current status and holder.

### `get-checkpoint`
```clarity
(get-checkpoint (checkpoint-id uint))
```
Retrieve specific checkpoint details including location, handler, and temperature.

### `get-product-history`
```clarity
(get-product-history (product-id uint))
```
Get list of all checkpoint IDs for a product (max 20). Enables reconstruction of complete journey.

**Returns**: `(ok (list checkpoint-ids))`

### `get-product-status`
```clarity
(get-product-status (product-id uint))
```
Get current product status.

**Returns**: `(ok status-string)`

### `is-product-expired`
```clarity
(is-product-expired (product-id uint))
```
Check if product has expired based on current block height.

**Returns**: `(ok bool)` - true if expired

### `get-manufacturer-products`
```clarity
(get-manufacturer-products (manufacturer principal))
```
Get statistics for a manufacturer. Currently returns verified product count.

**Returns**: `(ok {verified-count: uint})`

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action restricted to contract owner |
| u101 | `err-not-found` | Product or resource not found |
| u102 | `err-unauthorized` | Caller not authorized for action |
| u103 | `err-invalid-status` | Invalid status or parameter |
| u104 | `err-already-verified` | Product already verified |

## Events

The contract emits events for all major actions:
- `product-registered`: New product entered system
- `checkpoint-added`: Supply chain event recorded
- `custody-transferred`: Ownership changed hands
- `product-delivered`: Final delivery confirmed
- `product-verified`: Authenticity confirmed
- `product-status-updated`: Status changed
- `quality-issue-reported`: Problem documented
- `product-recalled`: Recall initiated
- `product-certified`: Certification added

## Usage Examples

### Complete Supply Chain Journey

#### 1. Manufacturing
```clarity
;; Manufacturer registers product
(contract-call? .supply-track register-product
  "Premium Arabica Coffee Beans - 1kg"
  "LOT-2024-Q1-0815"
  u1000        ;; manufacture-date (block height)
  u520000)     ;; expiry-date (~1 year later)

;; Record manufacturing checkpoint
(contract-call? .supply-track add-checkpoint
  u1                           ;; product-id
  "Medellín, Colombia - Factory A"
  "shipment"
  none                         ;; no temperature for coffee
  "Quality grade AA - Ready for export")
```

#### 2. International Shipping
```clarity
;; Transfer to shipping company
(contract-call? .supply-track transfer-custody
  u1
  'SP-SHIPPING-COMPANY)

;; Shipping company records departure
(contract-call? .supply-track add-checkpoint
  u1
  "Port of Cartagena, Colombia"
  "shipment"
  none
  "Container MSCU123456 - Ship: Pacific Trader")

;; Record arrival at destination
(contract-call? .supply-track add-checkpoint
  u1
  "Port of Long Beach, California"
  "arrival"
  none
  "Customs cleared - Ready for distribution")
```

#### 3. Distribution Center
```clarity
;; Transfer to distributor
(contract-call? .supply-track transfer-custody
  u1
  'SP-DISTRIBUTOR-WEST-COAST)

;; Record storage
(contract-call? .supply-track add-checkpoint
  u1
  "Oakland Distribution Center - Warehouse B"
  "storage"
  (some u210)  ;; 21°C storage temperature
  "Quality inspection passed")
```

#### 4. Retail Delivery
```clarity
;; Transfer to retailer
(contract-call? .supply-track transfer-custody
  u1
  'SP-SPECIALTY-COFFEE-SHOP)

;; Mark as delivered
(contract-call? .supply-track mark-delivered u1)

;; Final checkpoint
(contract-call? .supply-track add-checkpoint
  u1
  "Bay Area Specialty Coffee - San Francisco"
  "arrival"
  none
  "Ready for retail sale")
```

### Cold Chain Management (Pharmaceuticals)

```clarity
;; Register temperature-sensitive medication
(contract-call? .supply-track register-product
  "Insulin Vials - 10mL x 10"
  "PHARMA-INS-2024-0342"
  u1000
  u52560)  ;; 1-year expiry

;; Record temperature at each checkpoint
(contract-call? .supply-track add-checkpoint
  u2
  "Pharmaceutical Manufacturing - Basel"
  "shipment"
  (some u40)  ;; 4°C (stored as 40 for 1 decimal precision)
  "Cold chain initiated - Temp monitored")

(contract-call? .supply-track add-checkpoint
  u2
  "Frankfurt Airport - Cold Storage"
  "storage"
  (some u38)  ;; 3.8°C
  "24-hour cold storage - Temp stable")

;; Report temperature excursion
(contract-call? .supply-track report-quality-issue
  u2
  "Temperature spike to 8°C for 15 minutes during transfer - Within acceptable range per protocol")
```

### Product Recall Scenario

```clarity
;; Manufacturer discovers contamination
(contract-call? .supply-track recall-product
  u1
  "Precautionary recall due to potential allergen cross-contamination in facility on 2024-03-15")

;; Anyone can check product status
(contract-call? .supply-track get-product-status u1)
;; Returns: "recalled"

;; Downstream partners check their inventory
(contract-call? .supply-track get-product u1)
;; Shows: status: "recalled", enabling immediate action
```

### Product Authentication (Anti-Counterfeiting)

```clarity
;; Consumer scans QR code on luxury handbag
;; QR contains product-id: u42

;; Check if verified
(contract-call? .supply-track get-product u42)
;; verified: true → Authentic
;; verified: false → Potentially counterfeit

;; View complete journey
(contract-call? .supply-track get-product-history u42)
;; Returns: (u100 u101 u102 u103 u104)

;; Check each checkpoint
(contract-call? .supply-track get-checkpoint u100)
;; Shows: "Florence, Italy - Gucci Factory" - Confirms origin
```

## Supply Chain Scenarios

### Scenario 1: Fresh Food Supply Chain
```
Farm → Packing House → Cold Storage → Distribution Center → Grocery Store
  ↓         ↓              ↓                ↓                    ↓
Temp:    Temp: 4°C      Temp: 2°C       Temp: 3°C          Temp: 4°C
Checkpoints record temperature at every stage for food safety
```

### Scenario 2: Pharmaceutical Distribution
```
Manufacturer → Quality Lab → Airport → Hospital Pharmacy
      ↓            ↓            ↓              ↓
   Register    Certify    Cold Chain      Delivered
Full audit trail for regulatory compliance (FDA, EMA)
```

### Scenario 3: Luxury Goods Authentication
```
Factory → Authentication Center → Retailer → Consumer
   ↓              ↓                   ↓          ↓
Register      Verify              Transfer    Scan
Blockchain proof prevents counterfeiting
```

### Scenario 4: Electronics Supply Chain
```
Component Supplier → Assembly → Testing → Distributor → Retailer
        ↓               ↓          ↓           ↓           ↓
   Register         Checkpoint  Certify    Transfer    Deliver
Track components for warranty and recall management
```

## Industry Applications

### Food & Beverage
- **Traceability**: Farm-to-table journey
- **Food Safety**: Temperature monitoring, contamination tracking
- **Authenticity**: Organic, fair trade verification
- **Compliance**: FDA, FSMA requirements

### Pharmaceuticals
- **Cold Chain**: Temperature-controlled distribution
- **Compliance**: FDA 21 CFR Part 11, DSCSA
- **Anti-Counterfeiting**: Verify genuine medications
- **Recall Management**: Rapid batch identification

### Luxury Goods
- **Anti-Counterfeiting**: Blockchain certificate of authenticity
- **Provenance**: Verify origin and craftsmanship
- **Resale Market**: Authenticated pre-owned items
- **Warranty**: Track ownership for warranty claims

### Electronics
- **Component Tracking**: Critical for aerospace, automotive
- **Warranty Management**: Ownership and purchase verification
- **Recall Efficiency**: Identify affected serial numbers
- **Compliance**: RoHS, REACH regulations

### Agriculture
- **Organic Certification**: Verified organic supply chain
- **Fair Trade**: Labor and sourcing verification
- **Sustainability**: Carbon footprint tracking
- **Market Access**: Premium pricing for verified products

## Temperature Monitoring

### Temperature Encoding
To support decimal precision, multiply by 10:
- **4.0°C** → store as `u40`
- **-18.5°C** → store as `u-185` (if supporting negative via alternative encoding)
- **98.6°F** → store as `u986`

### Cold Chain Thresholds
```clarity
;; Check if temperature exceeds threshold
(define-read-only (is-temp-excursion (checkpoint-id uint))
  (match (map-get? checkpoints checkpoint-id)
    checkpoint (match (get temperature checkpoint)
      temp-value (ok (> temp-value u80))  ;; Threshold: 8°C
      (ok false))
    err-not-found))
```

## Security Considerations

### Authorization Controls
✅ **Product Registration**: Anyone can register (manufacturers self-register)
✅ **Custody Transfer**: Only current holder can transfer
✅ **Status Updates**: Only current holder can update
✅ **Product Recall**: Only manufacturer can recall
✅ **Verification**: Only contract owner can verify
✅ **Certification**: Only contract owner can certify

### Anti-Counterfeiting
✅ **Blockchain Immutability**: Records cannot be altered
✅ **Verification System**: Official authenticity confirmation
✅ **Complete Provenance**: Trace back to manufacturer
✅ **Multi-Party Validation**: Multiple independent verifications

### Data Integrity
✅ **Checkpoint Ordering**: Chronological via blockchain timestamps
✅ **Handler Attribution**: Every action linked to principal
✅ **Temperature Proof**: Objective sensor data recorded
✅ **Bounded History**: Max 20 checkpoints prevents unbounded growth

## Integration Examples

### QR Code Integration
```javascript
// Generate QR code with product ID
const productId = 42;
const qrData = {
  contractAddress: "SP...",
  productId: productId,
  verifyUrl: `https://supplytrack.app/verify/${productId}`
};

// Consumer scans and verifies
const product = await contract.getProduct(productId);
if (product.verified) {
  displayAuthentic(product);
} else {
  warnPotentialCounterfeit();
}
```

### IoT Sensor Integration
```javascript
// Temperature sensor automatically records checkpoint
setInterval(async () => {
  const currentTemp = await sensor.readTemperature();
  const tempEncoded = Math.round(currentTemp * 10);
  
  await contract.addCheckpoint(
    productId,
    gpsLocation,
    "storage",
    tempEncoded,
    `Automated reading: ${currentTemp}°C`
  );
}, 3600000); // Every hour
```

### Mobile App Consumer View
```javascript
// Scan product, show complete journey
const history = await contract.getProductHistory(productId);
const checkpoints = await Promise.all(
  history.map(id => contract.getCheckpoint(id))
);

// Display timeline
checkpoints.forEach(cp => {
  timeline.add({
    location: cp.location,
    date: blockToDate(cp.timestamp),
    handler: cp.handler,
    notes: cp.notes
  });
});
```

## Limitations & Constraints

### Checkpoint History
- Maximum 20 checkpoints per product
- For longer supply chains, consider:
  - Aggregating similar checkpoints
  - Off-chain storage with on-chain hashes
  - Multiple product entries for different supply chain stages

### Temperature Storage
- Optional temperature field
- Single temperature reading per checkpoint
- For continuous monitoring:
  - Average temperature over period
  - Link to off-chain time-series data via IPFS hash in notes

### Status Values
- Free-form string (32 characters)
- Consider standardizing in production:
  - Enum-like validation
  - Predefined status transitions
  - Status history tracking

## Future Enhancements

### High Priority
- [ ] Batch operations for multiple products
- [ ] Enhanced manufacturer statistics
- [ ] Checkpoint pagination for long histories
- [ ] Status transition validation
- [ ] Temperature threshold alerts

### Medium Priority
- [ ] Multi-signature verification for high-value items
- [ ] Integration with IoT platforms
- [ ] Carbon footprint calculation
- [ ] Sustainability scoring
- [ ] Compliance report generation

### Long Term
- [ ] Cross-chain product transfers
- [ ] AI-powered quality prediction
- [ ] Automated recall notifications
- [ ] Supply chain analytics dashboard
- [ ] Insurance integration for damaged goods

## Compliance Support

### FDA Requirements (Pharmaceuticals)
- ✅ Complete audit trail
- ✅ Temperature monitoring
- ✅ Tamper-proof records
- ✅ Rapid recall capability

### FSMA (Food Safety)
- ✅ Farm-to-fork traceability
- ✅ Temperature documentation
- ✅ Handler identification
- ✅ Lot/batch tracking

### ISO 9001 (Quality Management)
- ✅ Process documentation
- ✅ Quality issue tracking
- ✅ Corrective action records
- ✅ Supplier verification

## Development

### Prerequisites
- Clarinet CLI
- Stacks blockchain node
- Understanding of supply chain processes

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Contributing

Contributions welcome! Priority areas:
- Industry-specific templates
- IoT sensor integrations
- Analytics and reporting
- Mobile SDKs

## Resources

- [GS1 Standards](https://www.gs1.org) - Global supply chain standards
- [EPCIS](https://www.gs1.org/epcis) - Supply chain event sharing
- [ISO 28000](https://www.iso.org) - Supply chain security

## License

MIT License

---

**Contract Version**: 1.0.0  
**Network**: Stacks Blockchain  
**Language**: Clarity  
**Purpose**: Supply Chain Transparency & Product Authentication
