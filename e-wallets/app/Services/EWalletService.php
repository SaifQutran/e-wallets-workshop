<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Cache;

class EWalletService
{
    protected $baseUrl = 'https://wallets-workshop.dev-options.com/api';

    /**
     * Authenticate and get token
     */
    public function getToken()
    {
        // Cache the token to avoid logging in on every request. Token might expire, assuming 1 hour here.
        return Cache::remember('wallet_api_token', 3600, function () {
            $response = Http::acceptJson()->post("{$this->baseUrl}/login", [
                'email' => 'mokhtar@gmail.com', // Demo credentials from API docs
                'password' => '123456',
            ]);

            if ($response->successful() && $response->json('isSuccess')) {
                return $response->json('data.token');
            }

            throw new \Exception('Failed to authenticate with E-Wallet API');
        });
    }

    /**
     * Process a purchase using an e-wallet
     *
     * @param string $wallet ('floosak' or 'jaib')
     * @param float $amount
     * @param array $items
     * @param string|null $code (Required for jaib)
     * @return array
     */
    public function processPurchase(string $wallet, float $amount, array $items, ?string $code = null)
    {
        $token = $this->getToken();

        $data = [
            'wallet' => $wallet,
            'amount' => $amount,
            'items' => is_string($items) ? $items : json_encode($items),
        ];

        // Add code if payment is via Jaib
        if ($wallet === 'jaib') {
            $data['code'] = $code ?? '1112'; // default code if not provided
        }

        // Send purchase request
        $response = Http::withToken($token)
            ->acceptJson()
            ->post("{$this->baseUrl}/purchase", $data);

        return $this->translateResponse($response->json());
    }

    /**
     * Confirm a purchase using Floosak OTP
     *
     * @param string $walletReferenceId
     * @param string $otp
     * @param array $items
     * @return array
     */
    public function confirmPurchaseOTP(string $walletReferenceId, string $otp, array $items)
    {
        $token = $this->getToken();

        $data = [
            'wallet_reference_id' => $walletReferenceId,
            'otp' => $otp,
            'items' => is_string($items) ? $items : json_encode($items),
        ];

        // Send OTP confirmation request
        $response = Http::withToken($token)
            ->acceptJson()
            ->post("{$this->baseUrl}/purchase/confirm-otp", $data);

        return $this->translateResponse($response->json());
    }

    /**
     * Translate upstream API messages to Arabic
     *
     * @param array|null $responseData
     * @return array|null
     */
    private function translateResponse($responseData)
    {
        if (!$responseData) {
            return $responseData;
        }

        $translations = [
            'Payment failed' => 'فشلت عملية الدفع',
            'OTP sent successfully' => 'تم إرسال رمز التحقق (OTP) بنجاح',
            'Purchase completed successfully' => 'تمت عملية الشراء بنجاح',
            'Invalid wallet selected' => 'المحفظة المحددة غير صالحة',
            'Payment not found' => 'لم يتم العثور على عملية الدفع',
            'OTP confirmation is only supported for Floosak' => 'تأكيد رمز التحقق (OTP) مدعوم فقط لمحفظة فلوسك',
            'OTP confirmation failed' => 'فشل تأكيد رمز التحقق (OTP)',
            'Invalid Jaib code. Allowed codes: 1112, 1113, 1114, 1115, 1116.' => 'رمز جيب غير صالح. الرموز المسموح بها: 1112, 1113, 1114, 1115, 1116.',
            'Maximum allowed amount is 29999 YER.' => 'الحد الأقصى المسموح به للمبلغ هو 29999 ريال يمني.',
            'Invalid credentials' => 'بيانات الدخول غير صحيحة',
            'User registered successfully' => 'تم تسجيل المستخدم بنجاح',
            'Login successful' => 'تم تسجيل الدخول بنجاح',
            'Logged out successfully' => 'تم تسجيل الخروج بنجاح',
        ];

        if (isset($responseData['message']) && is_string($responseData['message'])) {
            $msg = $responseData['message'];
            foreach ($translations as $en => $ar) {
                if (stripos($msg, $en) !== false) {
                    $responseData['message'] = str_replace($en, $ar, $msg);
                    break; // Translate the first matched phrase
                }
            }
        }

        // Also check for Laravel validation errors passed through "message" or "errors"
        if (isset($responseData['errors']) && is_array($responseData['errors'])) {
            foreach ($responseData['errors'] as $field => $messages) {
                if (is_array($messages)) {
                    foreach ($messages as $idx => $errorMsg) {
                        foreach ($translations as $en => $ar) {
                            if (stripos($errorMsg, $en) !== false) {
                                $responseData['errors'][$field][$idx] = str_replace($en, $ar, $errorMsg);
                            }
                        }
                    }
                }
            }
        }

        return $responseData;
    }
}
