<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Services\EWalletService;

class HospitalController extends Controller
{
    protected $eWalletService;

    public function __construct(EWalletService $eWalletService)
    {
        $this->eWalletService = $eWalletService;
    }

    public function booking(Request $request)
    {
        // Add basic validation
        $request->validate([
            'wallet' => 'required|in:floosak,jaib',
            'patient_name' => 'required|string|max:255',
            'phone' => 'required|string',
            'age' => 'required|integer',
            'doctor_name' => 'required|string',
            'booking_price' => 'required|numeric|min:1',
            'code' => 'required_if:wallet,jaib',
        ]);

        try {
            // Create a fake item for the hospital booking
            $items = [
                [
                    'id' => uniqid(),
                    'name' => 'Consultation with ' . $request->doctor_name,
                    'quantity' => 1,
                    'price' => floatval($request->booking_price)
                ]
            ];

            // Process purchase using the EWalletService
            $response = $this->eWalletService->processPurchase(
                $request->wallet,
                $request->booking_price,
                $items,
                $request->code
            );

            if (isset($response['isSuccess']) && $response['isSuccess'] === true) {
                return response()->json([
                    'success' => true,
                    'message' => 'تم الحجز والدفع بنجاح',
                    'data' => array_merge($request->only(['patient_name', 'doctor_name']), [
                        'transaction' => $response['data'] ?? null
                    ])
                    ,'resonse'=>$response
                ], 200);
            }

            return response()->json([
                'success' => false,
                'message' => $response['message'] ?? 'فشلت عملية الدفع، تم إلغاء الحجز',
            ], 400);

        } catch (\Exception $e) {
            error_log('Booking Error: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'حدث خطأ أثناء عملية الحجز في المستشفى: ' . $e->getMessage(),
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
                    'message' => 'تم تأكيد رمز التحقق (OTP) والحجز بنجاح',
                    'data' => [
                        'transaction' => $response['data'] ?? null
                    ]
                ], 200);
            }

            return response()->json([
                'success' => false,
                'message' => $response['message'] ?? 'فشل تأكيد رمز التحقق (OTP)',
            ], 400);

        } catch (\Exception $e) {
            error_log('Confirm OTP Error: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'حدث خطأ أثناء تأكيد رمز التحقق (OTP): ' . $e->getMessage(),
                'error' => $e->getMessage()
            ], 500);
        }
    }
}
