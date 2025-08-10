Here’s a clean **README** for your **Block-Stream Subscriptions** project, with the icons removed and a concise yet clear explanation.

---

# Block-Stream Subscriptions

**Block-Stream Subscriptions** is a smart contract for prepaid, block-interval subscription management on the Stacks blockchain.
It allows merchants to create subscription plans, users to subscribe with prepayment, and merchants to claim accrued fees — all without automatic fund pulls or direct token transfers.
Only accounting is performed on-chain; payment handling happens externally.

---

## Features

* **Plan Creation** – Merchants can define subscription plans with:

  * Price per interval
  * Interval length in blocks
  * Plan name and activation status
* **Prepaid Subscriptions** – Subscribers can prepay for multiple intervals in advance.
* **Accrual-Based Claims** – Merchants claim earned amounts based on elapsed block intervals, up to the prepaid balance.
* **Manual Cancellation** – Either party can cancel a subscription.
* **Read-Only Accessors** – Retrieve plan or subscription details without state changes.

---

## Contract Details

### Errors

| Code   | Meaning             |
| ------ | ------------------- |
| `u500` | Unauthorized access |
| `u501` | Invalid input       |
| `u502` | Not found           |
| `u503` | Invalid status      |

---

## Data Structures

### Plans

* **merchant** – Principal that owns the plan
* **name** – Plan name (ASCII, max 80 chars)
* **price-per-interval** – Cost per interval (in smallest token unit)
* **interval-blocks** – Number of blocks per billing interval
* **active** – Boolean indicating availability
* **created-at** – Block height of plan creation

### Subscriptions

* **plan-id** – ID of associated plan
* **subscriber** – Principal who subscribed
* **start-block** – Block height when subscription started
* **prepaid-balance** – Remaining prepaid amount
* **last-claim-block** – Last block at which merchant claimed payment
* **status** – `1` = active, `2` = canceled

---

## Public Functions

1. **`(create-plan name price-per-interval interval-blocks)`**

   * Creates a new subscription plan.
2. **`(start-subscription plan-id prepaid-amount)`**

   * Starts a subscription with prepaid amount.
3. **`(claim subscription-id)`**

   * Merchant claims earned amount since last claim.
4. **`(cancel subscription-id)`**

   * Cancels a subscription (by subscriber or merchant).

---

## Read-Only Functions

* **`(get-plan plan-id)`** → Returns plan details.
* **`(get-subscription subscription-id)`** → Returns subscription details.

---

## Usage Flow

1. Merchant **creates a plan**.
2. User **starts subscription** with prepaid amount.
3. Over time, merchant **claims accrued amount**.
4. Subscription can be **canceled** at any time.
