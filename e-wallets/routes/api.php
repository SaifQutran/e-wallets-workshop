<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\ECommerceController;
use App\Http\Controllers\Api\HospitalController;

Route::post('/ecommerce/checkout', [ECommerceController::class, 'checkout']);
Route::post('/ecommerce/confirm-otp', [ECommerceController::class, 'confirmOtp']);
Route::post('/hospital/booking', [HospitalController::class, 'booking']);
Route::post('/hospital/confirm-otp', [HospitalController::class, 'confirmOtp']);
