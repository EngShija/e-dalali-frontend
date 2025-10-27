# ClickPesa Server Integration (Laravel sample)

This document contains minimal Laravel controller snippets showing how the backend might integrate with ClickPesa (mobile money and bank) and return responses the Flutter client expects.

> Note: ClickPesa is used here as a placeholder for a Tanzanian payment aggregator. Replace endpoints and payloads with the actual ClickPesa API documentation.

## Mobile payment initiation

Controller method (pseudo-code):

```php
public function initiateMobilePayment(Request $request)
{
    $validated = $request->validate([
        'listing_id' => 'required|integer',
        'amount' => 'required|numeric',
        'phone' => 'required|string',
        'provider' => 'required|string',
    ]);

    // Call ClickPesa SDK/API here to start transaction
    // Example: $resp = ClickPesa::chargeMobile($phone, $amount, $provider);

    if ($resp->success) {
        return response()->json(['message' => 'Payment initiated', 'data' => $resp->data], 200);
    }
    return response()->json(['message' => 'Failed to initiate payment', 'errors' => $resp->errors], 422);
}
```

## Bank payment initiation

```php
public function initiateBankPayment(Request $request)
{
    $validated = $request->validate([
        'listing_id' => 'required|integer',
        'amount' => 'required|numeric',
        'account_name' => 'required|string',
        'account_number' => 'required|string',
        'bank_name' => 'required|string',
    ]);

    // You might return bank details for the customer to make a transfer
    // or call an API to create a transfer request.

    $bankInstructions = [
        'account_name' => 'Owner Name',
        'account_number' => '1234567890',
        'bank_name' => 'XYZ Bank',
        'reference' => Str::random(10),
    ];

    return response()->json(['message' => 'Bank payment instructions', 'data' => $bankInstructions], 200);
}
```

## Transactions (store a pending transaction)

```php
public function storeTransaction(Request $request)
{
    $validated = $request->validate([
        'booking_id' => 'required|integer',
        'amount' => 'required|numeric',
        'payment_method' => 'required|string',
        'status' => 'required|string',
    ]);

    $tx = Transaction::create([
        'booking_id' => $validated['booking_id'],
        'amount' => $validated['amount'],
        'payment_method' => $validated['payment_method'],
        'status' => $validated['status'],
    ]);

    return response()->json(['message' => 'Transaction recorded', 'data' => $tx], 201);
}
```

## Booking creation (server-side)

Your booking controller already creates bookings. A recommended pattern is to create the booking server-side and, when the request indicates `payment_method == 'cash'`, also create a pending `Transaction` server-side and return both resources in the response. This avoids a second round-trip from the client and guarantees the transaction is linked atomically to the booking.

Controller example (app/Http/Controllers/Api/BookingController.php):

```php
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\Booking;
use App\Models\Transaction;
use Illuminate\Support\Str;

class BookingController extends Controller
{
    public function store(Request $request)
    {
        $validated = $request->validate([
            'listing_id' => 'required|integer',
            'start_date' => 'required|date',
            'end_date' => 'required|date|after:start_date',
            'guests' => 'nullable|integer',
            'payment_method' => 'nullable|string',
            'property_type' => 'nullable|string',
            'payment_mode' => 'nullable|string',
        ]);

        // create booking
        $booking = Booking::create([
            'listing_id' => $validated['listing_id'],
            'user_id' => $request->user()->id,
            'start_date' => $validated['start_date'],
            'end_date' => $validated['end_date'],
            'guests' => $validated['guests'] ?? 1,
            'payment_method' => $validated['payment_method'] ?? null,
            'property_type' => $validated['property_type'] ?? null,
            'payment_mode' => $validated['payment_mode'] ?? null,
        ]);

        $transaction = null;
        // If cash, create a pending transaction server-side
        if (($validated['payment_method'] ?? '') === 'cash') {
            // compute amount here based on listing price and nights or other business rules
            $nights = (new \Carbon\Carbon($validated['end_date']))->diffInDays(new \Carbon\Carbon($validated['start_date']));
            $amount = optional($booking->listing)->price ?? 0;
            if ($booking->property_type === 'house' && ($booking->payment_mode ?? '') === 'monthly') {
                $months = (int) ceil($nights / 30);
                $amount = $amount * $months;
            } else {
                $amount = $amount * max(1, $nights);
            }

            $transaction = Transaction::create([
                'booking_id' => $booking->id,
                'amount' => $amount,
                'payment_method' => 'cash',
                'status' => 'pending',
                'reference' => Str::upper(Str::random(10)),
            ]);
        }

        return response()->json([
            'message' => 'Booking created',
            'data' => [
                'booking' => $booking,
                'transaction' => $transaction,
            ],
        ], 201);
    }
}
```


Full Laravel example
--------------------

The following is a more complete example you can drop into your Laravel app. It includes routes, a controller, and a migration for transactions.

Routes (routes/api.php):

```php
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\TransactionController;

Route::post('/payments/clickpesa/mobile', [PaymentController::class, 'initiateMobilePayment'])->middleware('auth:api');
Route::post('/payments/clickpesa/bank', [PaymentController::class, 'initiateBankPayment'])->middleware('auth:api');
Route::post('/transactions', [TransactionController::class, 'store'])->middleware('auth:api');
Route::get('/transactions/{id}', [TransactionController::class, 'show'])->middleware('auth:api');
```

Controller (app/Http/Controllers/Api/PaymentController.php):

```php
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class PaymentController extends Controller
{
    public function initiateMobilePayment(Request $request)
    {
        $validated = $request->validate([
            'listing_id' => 'required|integer',
            'amount' => 'required|numeric',
            'phone' => 'required|string',
            'provider' => 'required|string',
        ]);

        // TODO: call ClickPesa API/SDK here. This example returns a simulated response.
        $resp = (object) ['success' => true, 'data' => [
            'provider' => $validated['provider'],
            'phone' => $validated['phone'],
            'reference' => Str::upper(Str::random(10)),
        ]];

        if ($resp->success) {
            return response()->json(['message' => 'Payment initiated', 'data' => $resp->data], 200);
        }

        return response()->json(['message' => 'Failed to initiate payment', 'errors' => $resp->errors ?? null], 422);
    }

    public function initiateBankPayment(Request $request)
    {
        $validated = $request->validate([
            'listing_id' => 'required|integer',
            'amount' => 'required|numeric',
            'account_name' => 'required|string',
            'account_number' => 'required|string',
            'bank_name' => 'required|string',
        ]);

        // Return bank instructions or call ClickPesa to initiate transfer
        $bankInstructions = [
            'account_name' => 'Owner Name',
            'account_number' => '1234567890',
            'bank_name' => 'XYZ Bank',
            'reference' => Str::upper(Str::random(10)),
        ];

        return response()->json(['message' => 'Bank payment instructions', 'data' => $bankInstructions], 200);
    }
}
```

Transaction controller and migration

Controller (app/Http/Controllers/Api/TransactionController.php):

```php
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Transaction;
use Illuminate\Http\Request;

class TransactionController extends Controller
{
    public function store(Request $request)
    {
        $validated = $request->validate([
            'booking_id' => 'required|integer',
            'amount' => 'required|numeric',
            'payment_method' => 'required|string',
            'status' => 'required|string',
            'reference' => 'nullable|string',
        ]);

        $tx = Transaction::create($validated);

        return response()->json(['message' => 'Transaction recorded', 'data' => $tx], 201);
    }

    public function show($id)
    {
        $tx = Transaction::find($id);
        if (! $tx) return response()->json(['message' => 'Not found'], 404);
        return response()->json($tx, 200);
    }
}
```

Migration example (database/migrations/xxxx_xx_xx_create_transactions_table.php):

```php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

class CreateTransactionsTable extends Migration
{
    public function up()
    {
        Schema::create('transactions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('booking_id')->constrained()->onDelete('cascade');
            $table->decimal('amount', 12, 2);
            $table->string('payment_method');
            $table->string('status')->default('pending');
            $table->string('reference')->nullable();
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('transactions');
    }
}
```

Notes
- You must replace the simulated ClickPesa sections with the real ClickPesa SDK/API calls using your credentials.
- Consider using webhooks from ClickPesa to update transaction status server-side rather than polling.
