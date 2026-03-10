<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Services\EWalletService;

class ECommerceController extends Controller
{
    protected $eWalletService;

    public function __construct(EWalletService $eWalletService)
    {
        $this->eWalletService = $eWalletService;
    }

    public function checkout(Request $request)
    {
        // Add basic validation
        $request->validate([
            'wallet' => 'required|in:floosak,jaib',
            'amount' => 'required|numeric|min:1',
            'items' => 'required|array',
            'code' => 'required_if:wallet,jaib',
        ]);

        try {
            // Process purchase using the EWalletService
            $response = $this->eWalletService->processPurchase(
                $request->wallet,
                $request->amount,
                $request->items,
                $request->code
            );

            if (isset($response['isSuccess']) && $response['isSuccess'] === true) {
                return response()->json([
                    'success' => true,
                    'message' => 'تم الدفع بنجاح',
                    'data' => $response['data'] ?? null
                ], 200);
            }

            return response()->json([
                'success' => false,
                'message' => $response['message'] ?? 'فشلت عملية الدفع',
            ], 400);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'An error occurred during checkout',
                'error' => $e->getMessage()
            ], 500);
        }
    }

    public function confirmOtp(Request $request)
    {
        $request->validate([
            'wallet_reference_id' => 'required',
            'otp' => 'required',
            'items' => 'required|array',
        ]);

        try {
            $response = $this->eWalletService->confirmPurchaseOTP(
                $request->wallet_reference_id,
                $request->otp,
                $request->items
            );

            if (isset($response['isSuccess']) && $response['isSuccess'] === true) {
                return response()->json([
                    'success' => true,
                    'message' => 'OTP confirmed and payment successful',
                    'data' => $response['data'] ?? null
                ], 200);
            }

            return response()->json([
                'success' => false,
                'message' => $response['message'] ?? 'OTP confirmation failed',
            ], 400);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'An error occurred during OTP confirmation',
                'error' => $e->getMessage()
            ], 500);
        }
    }
}
