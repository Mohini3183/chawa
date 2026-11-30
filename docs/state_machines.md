# State Machines

## Order State Transitions
1. `pending`: Order placed, waiting for seller acceptance.
2. `processing`: Seller accepted, preparing goods.
3. `readyForPickup`: Goods packaged, waiting for rider assignment.
4. `shipped`: Rider accepted, in transit to customer.
5. `delivered`: Customer received goods.
6. `cancelled`: Terminated before delivery.

## Shop Verification Flow
1. `unverified`: Initial state.
2. `pending`: Documents submitted, awaiting admin review.
3. `approved`: Verified, shop active.
4. `rejected`: Needs rework/resubmission.

## Complaint Resolution
1. `open`: Awaiting moderation.
2. `investigating`: Under review.
3. `resolved`: Moderation complete (action taken).
4. `dismissed`: Flagged as false report.
