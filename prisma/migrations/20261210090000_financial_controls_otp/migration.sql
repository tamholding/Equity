-- CreateEnum
CREATE TYPE "OtpPurpose" AS ENUM ('DEPOSIT', 'WITHDRAWAL');

-- AlterEnum
ALTER TYPE "AccountStatus" ADD VALUE 'RESTRICTED';

-- AlterEnum
-- This migration adds more than one value to an enum.
-- With PostgreSQL versions 11 and earlier, this is not possible
-- in a single migration. This can be worked around by creating
-- multiple migrations, each migration adding only one value to
-- the enum.


ALTER TYPE "RequestStatus" ADD VALUE 'AWAITING_VERIFICATION';
ALTER TYPE "RequestStatus" ADD VALUE 'ADDITIONAL_INFO';
ALTER TYPE "RequestStatus" ADD VALUE 'SECURITY_REVIEW';

-- AlterTable
ALTER TABLE "ClientAccount" ADD COLUMN     "depositEnabled" BOOLEAN NOT NULL DEFAULT true,
ADD COLUMN     "restrictedAt" TIMESTAMP(3),
ADD COLUMN     "restrictedById" TEXT,
ADD COLUMN     "restrictionReason" TEXT,
ADD COLUMN     "restrictionReviewAt" TIMESTAMP(3),
ADD COLUMN     "restrictionUntil" TIMESTAMP(3),
ADD COLUMN     "securityReviewDoneAt" TIMESTAMP(3),
ADD COLUMN     "securityReviewRequired" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "withdrawalEnabled" BOOLEAN NOT NULL DEFAULT true;

-- AlterTable
ALTER TABLE "PaymentMethod" ADD COLUMN     "feeFixed" DECIMAL(20,4),
ADD COLUMN     "feePercent" DECIMAL(6,4),
ADD COLUMN     "maxAmount" DECIMAL(20,4),
ADD COLUMN     "minAmount" DECIMAL(20,4);

-- AlterTable
ALTER TABLE "User" ADD COLUMN     "marketingOptIn" BOOLEAN NOT NULL DEFAULT true;

-- CreateTable
CREATE TABLE "OtpChallenge" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "purpose" "OtpPurpose" NOT NULL,
    "accountId" TEXT NOT NULL,
    "amount" DECIMAL(20,4) NOT NULL,
    "currency" VARCHAR(3) NOT NULL,
    "codeHash" TEXT NOT NULL,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "attempts" INTEGER NOT NULL DEFAULT 0,
    "maxAttempts" INTEGER NOT NULL,
    "sendCount" INTEGER NOT NULL DEFAULT 1,
    "lastSentAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "consumedAt" TIMESTAMP(3),
    "canceledAt" TIMESTAMP(3),
    "depositRequestId" TEXT,
    "withdrawalRequestId" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "OtpChallenge_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "OtpChallenge_userId_createdAt_idx" ON "OtpChallenge"("userId", "createdAt");

-- CreateIndex
CREATE INDEX "OtpChallenge_depositRequestId_idx" ON "OtpChallenge"("depositRequestId");

-- CreateIndex
CREATE INDEX "OtpChallenge_withdrawalRequestId_idx" ON "OtpChallenge"("withdrawalRequestId");

-- AddForeignKey
ALTER TABLE "OtpChallenge" ADD CONSTRAINT "OtpChallenge_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "OtpChallenge" ADD CONSTRAINT "OtpChallenge_accountId_fkey" FOREIGN KEY ("accountId") REFERENCES "ClientAccount"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "OtpChallenge" ADD CONSTRAINT "OtpChallenge_depositRequestId_fkey" FOREIGN KEY ("depositRequestId") REFERENCES "DepositRequest"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "OtpChallenge" ADD CONSTRAINT "OtpChallenge_withdrawalRequestId_fkey" FOREIGN KEY ("withdrawalRequestId") REFERENCES "WithdrawalRequest"("id") ON DELETE SET NULL ON UPDATE CASCADE;

