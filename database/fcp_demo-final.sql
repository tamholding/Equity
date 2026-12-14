--
-- PostgreSQL database dump
--

\restrict vixAtyp85BykJlRP5zRJEatdcyBMUjlPXXAgjZY2HSf0NcZis8px9dN33AhnyyK

-- Dumped from database version 16.15
-- Dumped by pg_dump version 16.15

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: AccountStatus; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."AccountStatus" AS ENUM (
    'PENDING',
    'ACTIVE',
    'SUSPENDED',
    'CLOSED',
    'RESTRICTED'
);


--
-- Name: AdjustmentKind; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."AdjustmentKind" AS ENUM (
    'REVERSAL',
    'CORRECTION'
);


--
-- Name: ArticleKind; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."ArticleKind" AS ENUM (
    'NEWS',
    'EDUCATION'
);


--
-- Name: AuthTokenKind; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."AuthTokenKind" AS ENUM (
    'EMAIL_VERIFY',
    'PASSWORD_RESET'
);


--
-- Name: Availability; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."Availability" AS ENUM (
    'AVAILABLE',
    'COMING_SOON',
    'UNAVAILABLE'
);


--
-- Name: ContactKind; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."ContactKind" AS ENUM (
    'SUPPORT',
    'PARTNER'
);


--
-- Name: ContactStatus; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."ContactStatus" AS ENUM (
    'NEW',
    'IN_PROGRESS',
    'CLOSED'
);


--
-- Name: KycStatus; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."KycStatus" AS ENUM (
    'NOT_STARTED',
    'PENDING',
    'VERIFIED',
    'REJECTED'
);


--
-- Name: NotificationType; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."NotificationType" AS ENUM (
    'TRANSACTION',
    'ACCOUNT',
    'DEPOSIT',
    'WITHDRAWAL',
    'ADMIN_MESSAGE',
    'SECURITY'
);


--
-- Name: OtpPurpose; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."OtpPurpose" AS ENUM (
    'DEPOSIT',
    'WITHDRAWAL'
);


--
-- Name: PaymentKind; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."PaymentKind" AS ENUM (
    'CARD',
    'WALLET',
    'BANK',
    'CRYPTO',
    'OTHER'
);


--
-- Name: RequestStatus; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."RequestStatus" AS ENUM (
    'PENDING',
    'UNDER_REVIEW',
    'APPROVED',
    'COMPLETED',
    'REJECTED',
    'CANCELLED',
    'AWAITING_VERIFICATION',
    'ADDITIONAL_INFO',
    'SECURITY_REVIEW'
);


--
-- Name: TxDirection; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."TxDirection" AS ENUM (
    'CREDIT',
    'DEBIT'
);


--
-- Name: TxSource; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."TxSource" AS ENUM (
    'ADMIN_MANUAL',
    'DEPOSIT_REQUEST',
    'WITHDRAWAL_REQUEST',
    'CORRECTION',
    'DEMO_SEED'
);


--
-- Name: TxStatus; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."TxStatus" AS ENUM (
    'PENDING_APPROVAL',
    'POSTED',
    'REJECTED'
);


--
-- Name: TxType; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."TxType" AS ENUM (
    'OPENING_BALANCE',
    'DEPOSIT',
    'WITHDRAWAL',
    'TRADING_PROFIT',
    'TRADING_LOSS',
    'BALANCE_CREDIT',
    'BALANCE_DEBIT',
    'BONUS',
    'COMMISSION',
    'FEE',
    'REFUND',
    'ADJUSTMENT',
    'REVERSAL'
);


--
-- Name: UserKind; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."UserKind" AS ENUM (
    'STAFF',
    'CLIENT'
);


--
-- Name: UserStatus; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."UserStatus" AS ENUM (
    'PENDING',
    'ACTIVE',
    'SUSPENDED'
);


--
-- Name: fcp_append_only(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fcp_append_only() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION '% is append-only', TG_TABLE_NAME;
END $$;


--
-- Name: fcp_tx_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fcp_tx_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'financial transactions cannot be deleted';
  END IF;
  IF OLD.status <> 'PENDING_APPROVAL' THEN
    RAISE EXCEPTION 'posted or rejected transactions are immutable (%)', OLD.reference;
  END IF;
  IF NEW."accountId" IS DISTINCT FROM OLD."accountId"
     OR NEW.amount IS DISTINCT FROM OLD.amount
     OR NEW.type IS DISTINCT FROM OLD.type
     OR NEW."effectiveType" IS DISTINCT FROM OLD."effectiveType"
     OR NEW.direction IS DISTINCT FROM OLD.direction
     OR NEW.currency IS DISTINCT FROM OLD.currency
     OR NEW."occurredAt" IS DISTINCT FROM OLD."occurredAt"
     OR NEW.reference IS DISTINCT FROM OLD.reference
     OR NEW."relatedId" IS DISTINCT FROM OLD."relatedId" THEN
    RAISE EXCEPTION 'transaction core fields are immutable (%)', OLD.reference;
  END IF;
  RETURN NEW;
END $$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: AccountBalanceHistory; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AccountBalanceHistory" (
    id text NOT NULL,
    "accountId" text NOT NULL,
    day date NOT NULL,
    "openingBalance" numeric(20,4) NOT NULL,
    "closingBalance" numeric(20,4) NOT NULL,
    deposits numeric(20,4) NOT NULL,
    withdrawals numeric(20,4) NOT NULL,
    profit numeric(20,4) NOT NULL,
    loss numeric(20,4) NOT NULL,
    credits numeric(20,4) NOT NULL,
    debits numeric(20,4) NOT NULL,
    "txCount" integer NOT NULL
);


--
-- Name: Article; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Article" (
    id text NOT NULL,
    slug text NOT NULL,
    kind public."ArticleKind" NOT NULL,
    category text NOT NULL,
    "titleAr" text NOT NULL,
    "titleEn" text NOT NULL,
    "excerptAr" text NOT NULL,
    "excerptEn" text NOT NULL,
    "bodyAr" text NOT NULL,
    "bodyEn" text NOT NULL,
    "imageUrl" text,
    "videoUrl" text,
    "sourceUrl" text,
    "publishedAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "isPublished" boolean DEFAULT false NOT NULL,
    "sortOrder" integer DEFAULT 0 NOT NULL
);


--
-- Name: AuditLog; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AuditLog" (
    id text NOT NULL,
    "actorId" text,
    "actorEmail" text,
    action text NOT NULL,
    "entityType" text NOT NULL,
    "entityId" text,
    before jsonb,
    after jsonb,
    reason text,
    ip text,
    "userAgent" text,
    "relatedIds" text[] DEFAULT ARRAY[]::text[],
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: AuthToken; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AuthToken" (
    id text NOT NULL,
    "userId" text NOT NULL,
    kind public."AuthTokenKind" NOT NULL,
    "tokenHash" text NOT NULL,
    "expiresAt" timestamp(3) without time zone NOT NULL,
    "usedAt" timestamp(3) without time zone,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: ClientAccount; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."ClientAccount" (
    id text NOT NULL,
    "accountNumber" text NOT NULL,
    "userId" text NOT NULL,
    currency character varying(3) NOT NULL,
    status public."AccountStatus" DEFAULT 'PENDING'::public."AccountStatus" NOT NULL,
    "isDemo" boolean DEFAULT false NOT NULL,
    label text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    "depositEnabled" boolean DEFAULT true NOT NULL,
    "restrictedAt" timestamp(3) without time zone,
    "restrictedById" text,
    "restrictionReason" text,
    "restrictionReviewAt" timestamp(3) without time zone,
    "restrictionUntil" timestamp(3) without time zone,
    "securityReviewDoneAt" timestamp(3) without time zone,
    "securityReviewRequired" boolean DEFAULT false NOT NULL,
    "withdrawalEnabled" boolean DEFAULT true NOT NULL
);


--
-- Name: ClientProfile; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."ClientProfile" (
    id text NOT NULL,
    "userId" text NOT NULL,
    phone text,
    country text,
    city text,
    address text,
    nationality text,
    "dateOfBirth" timestamp(3) without time zone,
    "avatarId" text,
    "kycStatus" public."KycStatus" DEFAULT 'NOT_STARTED'::public."KycStatus" NOT NULL,
    "adminNotes" text,
    "updatedAt" timestamp(3) without time zone NOT NULL
);


--
-- Name: ContactSubmission; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."ContactSubmission" (
    id text NOT NULL,
    kind public."ContactKind" NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    phone text,
    company text,
    subject text NOT NULL,
    message text NOT NULL,
    status public."ContactStatus" DEFAULT 'NEW'::public."ContactStatus" NOT NULL,
    ip text,
    "handledById" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: DepositRequest; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."DepositRequest" (
    id text NOT NULL,
    reference text NOT NULL,
    "accountId" text NOT NULL,
    "userId" text NOT NULL,
    amount numeric(20,4) NOT NULL,
    currency character varying(3) NOT NULL,
    "paymentMethodId" text,
    "clientNote" text,
    status public."RequestStatus" DEFAULT 'PENDING'::public."RequestStatus" NOT NULL,
    "infoRequest" text,
    "rejectionReason" text,
    "completedTxId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    CONSTRAINT dep_amount_positive CHECK ((amount > (0)::numeric))
);


--
-- Name: Faq; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Faq" (
    id text NOT NULL,
    "questionAr" text NOT NULL,
    "questionEn" text NOT NULL,
    "answerAr" text NOT NULL,
    "answerEn" text NOT NULL,
    category text DEFAULT 'general'::text NOT NULL,
    "sortOrder" integer DEFAULT 0 NOT NULL,
    "isActive" boolean DEFAULT true NOT NULL
);


--
-- Name: FinancialAdjustment; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."FinancialAdjustment" (
    id text NOT NULL,
    kind public."AdjustmentKind" NOT NULL,
    "originalTxId" text NOT NULL,
    "correctionTxId" text NOT NULL,
    reason text NOT NULL,
    "createdById" text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: FinancialDocument; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."FinancialDocument" (
    id text NOT NULL,
    "storageKey" text NOT NULL,
    "originalName" text NOT NULL,
    "mimeType" text NOT NULL,
    size integer NOT NULL,
    sha256 text NOT NULL,
    "transactionId" text,
    "depositRequestId" text,
    "withdrawalRequestId" text,
    "uploadedById" text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: FinancialTransaction; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."FinancialTransaction" (
    id text NOT NULL,
    seq bigint NOT NULL,
    reference text NOT NULL,
    "accountId" text NOT NULL,
    type public."TxType" NOT NULL,
    "effectiveType" public."TxType" NOT NULL,
    direction public."TxDirection" NOT NULL,
    amount numeric(20,4) NOT NULL,
    currency character varying(3) NOT NULL,
    status public."TxStatus" NOT NULL,
    "occurredAt" timestamp(3) without time zone NOT NULL,
    "postedAt" timestamp(3) without time zone,
    description text NOT NULL,
    source public."TxSource" NOT NULL,
    "externalReference" text,
    "idempotencyKey" text,
    "relatedId" text,
    "isDemo" boolean DEFAULT false NOT NULL,
    "adminNotes" text,
    "createdById" text,
    "approvedById" text,
    "rejectedById" text,
    "rejectionReason" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT tx_amount_positive CHECK ((amount > (0)::numeric))
);


--
-- Name: FinancialTransaction_seq_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public."FinancialTransaction_seq_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: FinancialTransaction_seq_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public."FinancialTransaction_seq_seq" OWNED BY public."FinancialTransaction".seq;


--
-- Name: LegalDocument; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."LegalDocument" (
    id text NOT NULL,
    slug text NOT NULL,
    "titleAr" text NOT NULL,
    "titleEn" text NOT NULL,
    "bodyAr" text NOT NULL,
    "bodyEn" text NOT NULL,
    version text DEFAULT 'draft'::text NOT NULL,
    "isPublished" boolean DEFAULT false NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL
);


--
-- Name: LoginSession; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."LoginSession" (
    id text NOT NULL,
    "userId" text NOT NULL,
    "tokenHash" text NOT NULL,
    ip text,
    "userAgent" text,
    "rememberMe" boolean DEFAULT false NOT NULL,
    "twoFactorPassed" boolean DEFAULT false NOT NULL,
    "stepUpAt" timestamp(3) without time zone,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "lastSeenAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "expiresAt" timestamp(3) without time zone NOT NULL,
    "revokedAt" timestamp(3) without time zone
);


--
-- Name: MediaAsset; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."MediaAsset" (
    id text NOT NULL,
    "storageKey" text NOT NULL,
    "originalName" text NOT NULL,
    "mimeType" text NOT NULL,
    size integer NOT NULL,
    "uploadedById" text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: Notification; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Notification" (
    id text NOT NULL,
    "userId" text NOT NULL,
    type public."NotificationType" NOT NULL,
    "titleAr" text NOT NULL,
    "titleEn" text NOT NULL,
    "bodyAr" text NOT NULL,
    "bodyEn" text NOT NULL,
    "readAt" timestamp(3) without time zone,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: OtpChallenge; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."OtpChallenge" (
    id text NOT NULL,
    "userId" text NOT NULL,
    purpose public."OtpPurpose" NOT NULL,
    "accountId" text NOT NULL,
    amount numeric(20,4) NOT NULL,
    currency character varying(3) NOT NULL,
    "codeHash" text NOT NULL,
    "expiresAt" timestamp(3) without time zone NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    "maxAttempts" integer NOT NULL,
    "sendCount" integer DEFAULT 1 NOT NULL,
    "lastSentAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "consumedAt" timestamp(3) without time zone,
    "canceledAt" timestamp(3) without time zone,
    "depositRequestId" text,
    "withdrawalRequestId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: PaymentMethod; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."PaymentMethod" (
    id text NOT NULL,
    key text NOT NULL,
    "nameAr" text NOT NULL,
    "nameEn" text NOT NULL,
    kind public."PaymentKind" NOT NULL,
    "descAr" text DEFAULT ''::text NOT NULL,
    "descEn" text DEFAULT ''::text NOT NULL,
    "logoUrl" text,
    "processingTimeAr" text DEFAULT ''::text NOT NULL,
    "processingTimeEn" text DEFAULT ''::text NOT NULL,
    "isIntegrated" boolean DEFAULT false NOT NULL,
    "depositEnabled" boolean DEFAULT false NOT NULL,
    "withdrawalEnabled" boolean DEFAULT false NOT NULL,
    "sortOrder" integer DEFAULT 0 NOT NULL,
    "isActive" boolean DEFAULT true NOT NULL,
    "feeFixed" numeric(20,4),
    "feePercent" numeric(6,4),
    "maxAmount" numeric(20,4),
    "minAmount" numeric(20,4)
);


--
-- Name: Permission; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Permission" (
    id text NOT NULL,
    key text NOT NULL,
    "group" text NOT NULL
);


--
-- Name: Platform; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Platform" (
    id text NOT NULL,
    slug text NOT NULL,
    "nameAr" text NOT NULL,
    "nameEn" text NOT NULL,
    "descAr" text NOT NULL,
    "descEn" text NOT NULL,
    "featuresAr" text[] DEFAULT ARRAY[]::text[],
    "featuresEn" text[] DEFAULT ARRAY[]::text[],
    "imageUrl" text,
    url text,
    availability public."Availability" DEFAULT 'COMING_SOON'::public."Availability" NOT NULL,
    "isIntegrated" boolean DEFAULT false NOT NULL,
    "sortOrder" integer DEFAULT 0 NOT NULL,
    "isActive" boolean DEFAULT true NOT NULL
);


--
-- Name: Product; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Product" (
    id text NOT NULL,
    slug text NOT NULL,
    icon text NOT NULL,
    "imageUrl" text,
    "nameAr" text NOT NULL,
    "nameEn" text NOT NULL,
    "shortAr" text NOT NULL,
    "shortEn" text NOT NULL,
    "detailAr" text NOT NULL,
    "detailEn" text NOT NULL,
    availability public."Availability" DEFAULT 'COMING_SOON'::public."Availability" NOT NULL,
    "sortOrder" integer DEFAULT 0 NOT NULL,
    "isActive" boolean DEFAULT true NOT NULL
);


--
-- Name: Promotion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Promotion" (
    id text NOT NULL,
    "titleAr" text NOT NULL,
    "titleEn" text NOT NULL,
    "descAr" text NOT NULL,
    "descEn" text NOT NULL,
    "termsAr" text NOT NULL,
    "termsEn" text NOT NULL,
    "imageUrl" text,
    "bonusPercent" numeric(6,2),
    "ctaUrl" text,
    "startsAt" timestamp(3) without time zone,
    "endsAt" timestamp(3) without time zone,
    "isActive" boolean DEFAULT false NOT NULL,
    "isAuthorized" boolean DEFAULT false NOT NULL,
    "sortOrder" integer DEFAULT 0 NOT NULL
);


--
-- Name: RequestEvent; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."RequestEvent" (
    id text NOT NULL,
    "depositRequestId" text,
    "withdrawalRequestId" text,
    "actorId" text NOT NULL,
    "actorRole" text NOT NULL,
    "fromStatus" public."RequestStatus",
    "toStatus" public."RequestStatus" NOT NULL,
    note text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: Role; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Role" (
    id text NOT NULL,
    key text NOT NULL,
    "nameEn" text NOT NULL,
    "nameAr" text NOT NULL,
    "isSystem" boolean DEFAULT false NOT NULL,
    "isStaff" boolean DEFAULT true NOT NULL
);


--
-- Name: RolePermission; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."RolePermission" (
    "roleId" text NOT NULL,
    "permissionId" text NOT NULL
);


--
-- Name: SecurityEvent; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."SecurityEvent" (
    id text NOT NULL,
    "userId" text,
    email text,
    type text NOT NULL,
    ip text,
    "userAgent" text,
    meta jsonb,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: SocialLink; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."SocialLink" (
    id text NOT NULL,
    platform text NOT NULL,
    url text NOT NULL,
    "sortOrder" integer DEFAULT 0 NOT NULL,
    "isActive" boolean DEFAULT true NOT NULL
);


--
-- Name: User; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."User" (
    id text NOT NULL,
    email text NOT NULL,
    "passwordHash" text NOT NULL,
    kind public."UserKind" NOT NULL,
    status public."UserStatus" DEFAULT 'ACTIVE'::public."UserStatus" NOT NULL,
    "roleId" text NOT NULL,
    "fullName" text NOT NULL,
    locale text DEFAULT 'ar'::text NOT NULL,
    "emailVerifiedAt" timestamp(3) without time zone,
    "totpSecretEnc" text,
    "totpEnabledAt" timestamp(3) without time zone,
    "recoveryCodes" text[] DEFAULT ARRAY[]::text[],
    "isDemo" boolean DEFAULT false NOT NULL,
    "failedLogins" integer DEFAULT 0 NOT NULL,
    "lockedUntil" timestamp(3) without time zone,
    "passwordChangedAt" timestamp(3) without time zone,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    "marketingOptIn" boolean DEFAULT true NOT NULL
);


--
-- Name: WebsiteSection; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."WebsiteSection" (
    id text NOT NULL,
    key text NOT NULL,
    type text NOT NULL,
    "sortOrder" integer NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    content jsonb NOT NULL,
    draft jsonb,
    "publishedAt" timestamp(3) without time zone,
    "updatedAt" timestamp(3) without time zone NOT NULL
);


--
-- Name: WebsiteSetting; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."WebsiteSetting" (
    key text NOT NULL,
    value jsonb NOT NULL,
    draft jsonb,
    "updatedAt" timestamp(3) without time zone NOT NULL
);


--
-- Name: WithdrawalRequest; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."WithdrawalRequest" (
    id text NOT NULL,
    reference text NOT NULL,
    "accountId" text NOT NULL,
    "userId" text NOT NULL,
    amount numeric(20,4) NOT NULL,
    currency character varying(3) NOT NULL,
    "paymentMethodId" text,
    "destinationDetails" text NOT NULL,
    "clientNote" text,
    status public."RequestStatus" DEFAULT 'PENDING'::public."RequestStatus" NOT NULL,
    "infoRequest" text,
    "rejectionReason" text,
    "completedTxId" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    CONSTRAINT wd_amount_positive CHECK ((amount > (0)::numeric))
);


--
-- Name: _prisma_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public._prisma_migrations (
    id character varying(36) NOT NULL,
    checksum character varying(64) NOT NULL,
    finished_at timestamp with time zone,
    migration_name character varying(255) NOT NULL,
    logs text,
    rolled_back_at timestamp with time zone,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    applied_steps_count integer DEFAULT 0 NOT NULL
);


--
-- Name: FinancialTransaction seq; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."FinancialTransaction" ALTER COLUMN seq SET DEFAULT nextval('public."FinancialTransaction_seq_seq"'::regclass);


--
-- Data for Name: AccountBalanceHistory; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."AccountBalanceHistory" (id, "accountId", day, "openingBalance", "closingBalance", deposits, withdrawals, profit, loss, credits, debits, "txCount") FROM stdin;
cmxg0z7ln000hc49ghcjr1osj	cmxg0z7hk000ec49gw00ker8c	2026-08-11	0.0000	25000.0000	0.0000	0.0000	0.0000	0.0000	25000.0000	0.0000	1
cmxg0z7mx000mc49g2tcn2g0p	cmxg0z7hk000ec49gw00ker8c	2026-08-13	25000.0000	25156.2500	0.0000	0.0000	156.2500	0.0000	0.0000	0.0000	1
cmxg0z7o3000rc49g4i463xzb	cmxg0z7hk000ec49gw00ker8c	2026-08-17	25156.2500	25424.8600	0.0000	0.0000	268.6100	0.0000	0.0000	0.0000	1
cmxg0z7pk000wc49gr9m51scf	cmxg0z7hk000ec49gw00ker8c	2026-08-18	25424.8600	25535.1200	0.0000	0.0000	110.2600	0.0000	0.0000	0.0000	1
cmxg0z7qp0011c49gxeut5igx	cmxg0z7hk000ec49gw00ker8c	2026-08-19	25535.1200	25195.6900	0.0000	0.0000	0.0000	339.4300	0.0000	0.0000	1
cmxg0z7rq0016c49g0k0c0wp4	cmxg0z7hk000ec49gw00ker8c	2026-08-20	25195.6900	25516.1000	0.0000	0.0000	320.4100	0.0000	0.0000	0.0000	1
cmxg0z7st001bc49gj2shw0qr	cmxg0z7hk000ec49gw00ker8c	2026-08-25	25516.1000	25212.1900	0.0000	0.0000	0.0000	303.9100	0.0000	0.0000	1
cmxg0z7ty001gc49gm2i68dke	cmxg0z7hk000ec49gw00ker8c	2026-08-26	25212.1900	24839.0300	0.0000	0.0000	0.0000	373.1600	0.0000	0.0000	1
cmxg0z7ux001lc49gl67624j2	cmxg0z7hk000ec49gw00ker8c	2026-08-27	24839.0300	24975.5200	0.0000	0.0000	136.4900	0.0000	0.0000	0.0000	1
cmxg0z7w0001qc49gngxoi0tv	cmxg0z7hk000ec49gw00ker8c	2026-09-01	24975.5200	25037.5900	0.0000	0.0000	62.0700	0.0000	0.0000	0.0000	1
cmxg0z7z0001vc49gudnxvvpa	cmxg0z7hk000ec49gw00ker8c	2026-09-02	25037.5900	24624.4600	0.0000	0.0000	0.0000	413.1300	0.0000	0.0000	1
cmxg0z80v0020c49g9thjf372	cmxg0z7hk000ec49gw00ker8c	2026-09-07	24624.4600	25071.8800	0.0000	0.0000	447.4200	0.0000	0.0000	0.0000	1
cmxg0z83l002ac49g7zmz6bue	cmxg0z7hk000ec49gw00ker8c	2026-09-09	25071.8800	24843.2700	0.0000	0.0000	0.0000	203.8300	0.0000	24.7800	2
cmxg0z84s002fc49gelkfeecg	cmxg0z7hk000ec49gw00ker8c	2026-09-14	24843.2700	25041.6800	0.0000	0.0000	198.4100	0.0000	0.0000	0.0000	1
cmxg0z85s002kc49gkn96rpja	cmxg0z7hk000ec49gw00ker8c	2026-09-16	25041.6800	25408.0800	0.0000	0.0000	366.4000	0.0000	0.0000	0.0000	1
cmxg0z86z002pc49gop31ad2t	cmxg0z7hk000ec49gw00ker8c	2026-09-20	25408.0800	25583.6600	0.0000	0.0000	175.5800	0.0000	0.0000	0.0000	1
cmxg0z887002uc49g51z1esdp	cmxg0z7hk000ec49gw00ker8c	2026-09-22	25583.6600	25769.8600	0.0000	0.0000	186.2000	0.0000	0.0000	0.0000	1
cmxg0z89e002zc49gacwre24y	cmxg0z7hk000ec49gw00ker8c	2026-09-23	25769.8600	25333.5500	0.0000	0.0000	0.0000	436.3100	0.0000	0.0000	1
cmxg0z8bk0039c49ggfudyp22	cmxg0z7hk000ec49gw00ker8c	2026-09-24	25333.5500	25390.0100	0.0000	0.0000	76.0100	0.0000	0.0000	19.5500	2
cmxg0z8cu003ec49g8vxy07a6	cmxg0z7hk000ec49gw00ker8c	2026-09-27	25390.0100	25283.0400	0.0000	0.0000	0.0000	106.9700	0.0000	0.0000	1
cmxg0z8ea003jc49g3uh3spre	cmxg0z7hk000ec49gw00ker8c	2026-09-28	25283.0400	24741.6900	0.0000	541.3500	0.0000	0.0000	0.0000	0.0000	1
cmxg0z8fl003oc49gyd4sxw2d	cmxg0z7hk000ec49gw00ker8c	2026-09-30	24741.6900	24694.2300	0.0000	0.0000	0.0000	47.4600	0.0000	0.0000	1
cmxg0z8gm003tc49go079dko1	cmxg0z7hk000ec49gw00ker8c	2026-10-01	24694.2300	24427.9300	0.0000	0.0000	0.0000	266.3000	0.0000	0.0000	1
cmxg0z8ho003yc49g5hidqlb5	cmxg0z7hk000ec49gw00ker8c	2026-10-04	24427.9300	24342.7900	0.0000	0.0000	0.0000	85.1400	0.0000	0.0000	1
cmxg0z8il0043c49goolpb2qq	cmxg0z7hk000ec49gw00ker8c	2026-10-05	24342.7900	24687.8400	0.0000	0.0000	345.0500	0.0000	0.0000	0.0000	1
cmxg0z8je0048c49gr18zhdfv	cmxg0z7hk000ec49gw00ker8c	2026-10-06	24687.8400	24972.8900	0.0000	0.0000	285.0500	0.0000	0.0000	0.0000	1
cmxg0z8k9004dc49g6uklbct5	cmxg0z7hk000ec49gw00ker8c	2026-10-07	24972.8900	25365.4600	0.0000	0.0000	392.5700	0.0000	0.0000	0.0000	1
cmxg0z8la004ic49ginvoaesp	cmxg0z7hk000ec49gw00ker8c	2026-10-08	25365.4600	25537.3100	0.0000	0.0000	171.8500	0.0000	0.0000	0.0000	1
cmxg0z8mf004nc49genfplw3f	cmxg0z7hk000ec49gw00ker8c	2026-10-11	25537.3100	24692.6400	0.0000	844.6700	0.0000	0.0000	0.0000	0.0000	1
cmxg0z8nc004sc49gx1p5cwrk	cmxg0z7hk000ec49gw00ker8c	2026-10-12	24692.6400	24956.3500	0.0000	0.0000	263.7100	0.0000	0.0000	0.0000	1
cmxg0z8o8004xc49gc2740cc6	cmxg0z7hk000ec49gw00ker8c	2026-10-13	24956.3500	24711.9900	0.0000	0.0000	0.0000	244.3600	0.0000	0.0000	1
cmxg0z8pc0052c49gmo6yybh7	cmxg0z7hk000ec49gw00ker8c	2026-10-14	24711.9900	24857.3300	0.0000	0.0000	145.3400	0.0000	0.0000	0.0000	1
cmxg0z8qc0057c49gkg7we26z	cmxg0z7hk000ec49gw00ker8c	2026-10-15	24857.3300	25258.8400	0.0000	0.0000	401.5100	0.0000	0.0000	0.0000	1
cmxg0z8rc005cc49g7im3soyw	cmxg0z7hk000ec49gw00ker8c	2026-10-18	25258.8400	25685.8800	0.0000	0.0000	427.0400	0.0000	0.0000	0.0000	1
cmxg0z8s9005hc49gyh1ilyog	cmxg0z7hk000ec49gw00ker8c	2026-10-20	25685.8800	25829.4700	0.0000	0.0000	143.5900	0.0000	0.0000	0.0000	1
cmxg0z8u2005rc49gji4lusig	cmxg0z7hk000ec49gw00ker8c	2026-10-21	25829.4700	25843.9200	0.0000	0.0000	32.2900	0.0000	0.0000	17.8400	2
cmxg0z8v2005wc49g53e4387m	cmxg0z7hk000ec49gw00ker8c	2026-10-22	25843.9200	26172.6500	0.0000	0.0000	328.7300	0.0000	0.0000	0.0000	1
cmxg0z8vz0061c49gad6r417v	cmxg0z7hk000ec49gw00ker8c	2026-10-25	26172.6500	25872.8000	0.0000	0.0000	0.0000	299.8500	0.0000	0.0000	1
cmxg4ugiy001epl5w80i97h5q	cmxg4ugay0017pl5w7wes0o06	2026-12-09	0.0000	100.0000	100.0000	0.0000	0.0000	0.0000	0.0000	0.0000	1
cmxg0z8xy006bc49gs369h6hi	cmxg0z7hk000ec49gw00ker8c	2026-10-27	25872.8000	25434.7400	0.0000	0.0000	0.0000	429.5200	0.0000	8.5400	2
cmxg0z8yt006gc49g0kcpg8tc	cmxg0z7hk000ec49gw00ker8c	2026-10-29	25434.7400	25614.1400	0.0000	0.0000	179.4000	0.0000	0.0000	0.0000	1
cmxg4sci2005spl65129oyrjy	cmxg4scbe005lpl657hlaiqod	2026-12-09	0.0000	100.0000	100.0000	0.0000	0.0000	0.0000	0.0000	0.0000	1
cmxg4wmg1002opl5ji4fkh4d0	cmxg4wlwv002hpl5j3v6go59e	2026-12-09	0.0000	100.0000	100.0000	0.0000	0.0000	0.0000	0.0000	0.0000	1
cmxg0z9o600acc49gyk2775br	cmxg0z7hk000ec49gw00ker8c	2026-10-30	25614.1400	25714.1400	0.0000	0.0000	0.0000	0.0000	100.0000	0.0000	1
cmxg0z9o600adc49gwlbpb58j	cmxg0z7hk000ec49gw00ker8c	2026-11-01	25714.1400	26005.6600	0.0000	0.0000	291.5200	0.0000	0.0000	0.0000	1
cmxg0z9o600aec49gql0xf374	cmxg0z7hk000ec49gw00ker8c	2026-11-02	26005.6600	27225.4000	1219.7400	0.0000	0.0000	0.0000	0.0000	0.0000	1
cmxg0z9o600afc49gerpze3w7	cmxg0z7hk000ec49gw00ker8c	2026-11-03	27225.4000	27092.7300	0.0000	0.0000	0.0000	132.6700	0.0000	0.0000	1
cmxg0z9o600agc49gytrgshot	cmxg0z7hk000ec49gw00ker8c	2026-11-04	27092.7300	27075.9100	0.0000	0.0000	0.0000	0.0000	0.0000	16.8200	1
cmxg0z9o600ahc49ggi62o3d7	cmxg0z7hk000ec49gw00ker8c	2026-11-08	27075.9100	26819.7300	0.0000	0.0000	0.0000	256.1800	0.0000	0.0000	1
cmxg0z9o600aic49gt84sdoqh	cmxg0z7hk000ec49gw00ker8c	2026-11-09	26819.7300	26560.5100	0.0000	0.0000	0.0000	259.2200	0.0000	0.0000	1
cmxg0z9o600ajc49g2flduw6y	cmxg0z7hk000ec49gw00ker8c	2026-11-11	26560.5100	26516.6400	0.0000	0.0000	0.0000	43.8700	0.0000	0.0000	1
cmxg0z9o600akc49g8i67rgzq	cmxg0z7hk000ec49gw00ker8c	2026-11-12	26516.6400	26421.7700	0.0000	0.0000	0.0000	94.8700	0.0000	0.0000	1
cmxg0z9o600alc49gh1eej81a	cmxg0z7hk000ec49gw00ker8c	2026-11-15	26421.7700	26074.7500	0.0000	0.0000	0.0000	347.0200	0.0000	0.0000	1
cmxg0z9o600amc49go69bntbf	cmxg0z7hk000ec49gw00ker8c	2026-11-18	26074.7500	26033.0700	0.0000	0.0000	0.0000	41.6800	0.0000	0.0000	1
cmxg0z9o600anc49g2v2493m8	cmxg0z7hk000ec49gw00ker8c	2026-11-19	26033.0700	25545.6500	0.0000	831.2500	358.8300	0.0000	0.0000	15.0000	3
cmxg0z9o600aoc49g7slh27m8	cmxg0z7hk000ec49gw00ker8c	2026-11-22	25545.6500	25976.7400	0.0000	0.0000	431.0900	0.0000	0.0000	0.0000	1
cmxg0z9o600apc49gj0q8vc3g	cmxg0z7hk000ec49gw00ker8c	2026-11-23	25976.7400	25836.1200	0.0000	0.0000	0.0000	140.6200	0.0000	0.0000	1
cmxg0z9o600aqc49gbr0zca5m	cmxg0z7hk000ec49gw00ker8c	2026-11-24	25836.1200	25467.4000	0.0000	0.0000	0.0000	368.7200	0.0000	0.0000	1
cmxg0z9o600arc49gjjdb046j	cmxg0z7hk000ec49gw00ker8c	2026-11-25	25467.4000	25861.4100	0.0000	0.0000	394.0100	0.0000	0.0000	0.0000	1
cmxg0z9o600asc49gvsfi743x	cmxg0z7hk000ec49gw00ker8c	2026-11-26	25861.4100	25579.3100	0.0000	0.0000	0.0000	282.1000	0.0000	0.0000	1
cmxg0z9o700atc49gp5jx73un	cmxg0z7hk000ec49gw00ker8c	2026-11-29	25579.3100	25350.2800	0.0000	0.0000	0.0000	229.0300	0.0000	0.0000	1
cmxg0z9o700auc49gfgkhb1x5	cmxg0z7hk000ec49gw00ker8c	2026-11-30	25350.2800	25103.9800	0.0000	0.0000	0.0000	246.3000	0.0000	0.0000	1
cmxg0z9o700avc49g2s71u5os	cmxg0z7hk000ec49gw00ker8c	2026-12-07	25103.9800	25492.6400	0.0000	0.0000	388.6600	0.0000	0.0000	0.0000	1
cmxg0z9o700awc49gp52z1joc	cmxg0z7hk000ec49gw00ker8c	2026-12-08	25492.6400	25782.9800	0.0000	0.0000	350.0200	59.6800	0.0000	0.0000	2
cmxg0z9r200bdc49gjedbwzis	cmxg0z9q400bac49g7i1g0rbu	2026-07-27	0.0000	12000.0000	0.0000	0.0000	0.0000	0.0000	12000.0000	0.0000	1
cmxg0z9s700bic49ghn3x7xqf	cmxg0z9q400bac49g7i1g0rbu	2026-08-02	12000.0000	12181.3500	0.0000	0.0000	181.3500	0.0000	0.0000	0.0000	1
cmxg0z9t700bnc49g08vntv6k	cmxg0z9q400bac49g7i1g0rbu	2026-08-03	12181.3500	12113.0800	0.0000	0.0000	0.0000	68.2700	0.0000	0.0000	1
cmxg0z9vj00bxc49g2c1mm9gn	cmxg0z9q400bac49g7i1g0rbu	2026-08-04	12113.0800	11653.6500	0.0000	527.9500	68.5200	0.0000	0.0000	0.0000	2
cmxg0z9wi00c2c49gboovsdxm	cmxg0z9q400bac49g7i1g0rbu	2026-08-05	11653.6500	11720.9900	0.0000	0.0000	67.3400	0.0000	0.0000	0.0000	1
cmxg0z9xw00c7c49gx718hyq1	cmxg0z9q400bac49g7i1g0rbu	2026-08-06	11720.9900	11641.1900	0.0000	0.0000	0.0000	79.8000	0.0000	0.0000	1
cmxg0z9z300ccc49gyu3oy215	cmxg0z9q400bac49g7i1g0rbu	2026-08-09	11641.1900	11582.2500	0.0000	0.0000	0.0000	58.9400	0.0000	0.0000	1
cmxg0za0a00chc49gheqpzj6n	cmxg0z9q400bac49g7i1g0rbu	2026-08-11	11582.2500	11535.8900	0.0000	0.0000	0.0000	46.3600	0.0000	0.0000	1
cmxg0za1e00cmc49gb8wa9aem	cmxg0z9q400bac49g7i1g0rbu	2026-08-12	11535.8900	11582.8700	0.0000	0.0000	46.9800	0.0000	0.0000	0.0000	1
cmxg0za2c00crc49g903hgx3m	cmxg0z9q400bac49g7i1g0rbu	2026-08-13	11582.8700	11655.2800	0.0000	0.0000	72.4100	0.0000	0.0000	0.0000	1
cmxg0za3c00cwc49gxe5r5d5j	cmxg0z9q400bac49g7i1g0rbu	2026-08-16	11655.2800	11740.8600	0.0000	0.0000	85.5800	0.0000	0.0000	0.0000	1
cmxg0za4d00d1c49gexxv9bbe	cmxg0z9q400bac49g7i1g0rbu	2026-08-17	11740.8600	11766.6700	0.0000	0.0000	25.8100	0.0000	0.0000	0.0000	1
cmxg0za5e00d6c49g87a5hwpv	cmxg0z9q400bac49g7i1g0rbu	2026-08-18	11766.6700	11957.1100	0.0000	0.0000	190.4400	0.0000	0.0000	0.0000	1
cmxg0za6c00dbc49g6y7onys5	cmxg0z9q400bac49g7i1g0rbu	2026-08-19	11957.1100	11757.6900	0.0000	0.0000	0.0000	199.4200	0.0000	0.0000	1
cmxg0za7d00dgc49gh5z82bgw	cmxg0z9q400bac49g7i1g0rbu	2026-08-20	11757.6900	11973.1700	0.0000	0.0000	215.4800	0.0000	0.0000	0.0000	1
cmxg0za8e00dlc49gknyjgavo	cmxg0z9q400bac49g7i1g0rbu	2026-08-24	11973.1700	11813.1500	0.0000	0.0000	0.0000	160.0200	0.0000	0.0000	1
cmxg0za9d00dqc49gcitbfyf4	cmxg0z9q400bac49g7i1g0rbu	2026-08-25	11813.1500	11971.1300	0.0000	0.0000	157.9800	0.0000	0.0000	0.0000	1
cmxg0zaam00dvc49gip87cdg4	cmxg0z9q400bac49g7i1g0rbu	2026-08-26	11971.1300	12165.9200	0.0000	0.0000	194.7900	0.0000	0.0000	0.0000	1
cmxg0zacp00e5c49gdz5ksvwr	cmxg0z9q400bac49g7i1g0rbu	2026-08-27	12165.9200	11486.3900	0.0000	640.8300	0.0000	38.7000	0.0000	0.0000	2
cmxg0zads00eac49g7mocxwtf	cmxg0z9q400bac49g7i1g0rbu	2026-08-31	11486.3900	11384.3600	0.0000	0.0000	0.0000	102.0300	0.0000	0.0000	1
cmxg0zaet00efc49gl5jx7zd5	cmxg0z9q400bac49g7i1g0rbu	2026-09-01	11384.3600	11367.0800	0.0000	0.0000	0.0000	17.2800	0.0000	0.0000	1
cmxg0zafz00ekc49g2luxro74	cmxg0z9q400bac49g7i1g0rbu	2026-09-02	11367.0800	11579.3900	0.0000	0.0000	212.3100	0.0000	0.0000	0.0000	1
cmxg0zah000epc49geyq9rqvb	cmxg0z9q400bac49g7i1g0rbu	2026-09-03	11579.3900	11794.6500	0.0000	0.0000	215.2600	0.0000	0.0000	0.0000	1
cmxg0zahy00euc49gthr4zn4j	cmxg0z9q400bac49g7i1g0rbu	2026-09-06	11794.6500	11737.6100	0.0000	0.0000	0.0000	57.0400	0.0000	0.0000	1
cmxg0zaiw00ezc49g8uj833bu	cmxg0z9q400bac49g7i1g0rbu	2026-09-07	11737.6100	11768.4900	0.0000	0.0000	30.8800	0.0000	0.0000	0.0000	1
cmxg0zajx00f4c49gszguuka5	cmxg0z9q400bac49g7i1g0rbu	2026-09-09	11768.4900	11751.2500	0.0000	0.0000	0.0000	17.2400	0.0000	0.0000	1
cmxg0zaku00f9c49ge5swucrc	cmxg0z9q400bac49g7i1g0rbu	2026-09-10	11751.2500	11869.5400	0.0000	0.0000	118.2900	0.0000	0.0000	0.0000	1
cmxg0zalv00fec49geqqejnsq	cmxg0z9q400bac49g7i1g0rbu	2026-09-14	11869.5400	11771.1600	0.0000	0.0000	0.0000	98.3800	0.0000	0.0000	1
cmxg0zamu00fjc49gnva758wf	cmxg0z9q400bac49g7i1g0rbu	2026-09-16	11771.1600	11727.6200	0.0000	0.0000	0.0000	43.5400	0.0000	0.0000	1
cmxg0zanr00foc49gcwf5e44p	cmxg0z9q400bac49g7i1g0rbu	2026-09-17	11727.6200	11812.4900	0.0000	0.0000	84.8700	0.0000	0.0000	0.0000	1
cmxg0zaos00ftc49gv00tcnoe	cmxg0z9q400bac49g7i1g0rbu	2026-09-20	11812.4900	11842.1100	0.0000	0.0000	29.6200	0.0000	0.0000	0.0000	1
cmxg0zapp00fyc49gog60sn5n	cmxg0z9q400bac49g7i1g0rbu	2026-09-21	11842.1100	11992.8400	0.0000	0.0000	150.7300	0.0000	0.0000	0.0000	1
cmxg0zarn00g8c49g4yy8dcry	cmxg0z9q400bac49g7i1g0rbu	2026-09-22	11992.8400	12695.5400	661.4000	0.0000	41.3000	0.0000	0.0000	0.0000	2
cmxg0zasq00gdc49gwkfa2ajt	cmxg0z9q400bac49g7i1g0rbu	2026-09-23	12695.5400	12911.2000	0.0000	0.0000	215.6600	0.0000	0.0000	0.0000	1
cmxg0zatt00gic49g15sfcbfx	cmxg0z9q400bac49g7i1g0rbu	2026-09-27	12911.2000	12977.1000	0.0000	0.0000	65.9000	0.0000	0.0000	0.0000	1
cmxg0zav300gnc49gonvm9ftj	cmxg0z9q400bac49g7i1g0rbu	2026-09-28	12977.1000	12874.1600	0.0000	0.0000	0.0000	102.9400	0.0000	0.0000	1
cmxg0zaw700gsc49gs8ao4axi	cmxg0z9q400bac49g7i1g0rbu	2026-09-29	12874.1600	12929.6800	0.0000	0.0000	55.5200	0.0000	0.0000	0.0000	1
cmxg0zax700gxc49g1cw2ucto	cmxg0z9q400bac49g7i1g0rbu	2026-10-01	12929.6800	12899.6000	0.0000	0.0000	0.0000	30.0800	0.0000	0.0000	1
cmxg0zaya00h2c49g13yz6mda	cmxg0z9q400bac49g7i1g0rbu	2026-10-04	12899.6000	12851.7900	0.0000	0.0000	0.0000	47.8100	0.0000	0.0000	1
cmxg0zaz900h7c49gjlrmq87b	cmxg0z9q400bac49g7i1g0rbu	2026-10-05	12851.7900	12756.5400	0.0000	0.0000	0.0000	95.2500	0.0000	0.0000	1
cmxg0zb0e00hcc49gc9vq8oim	cmxg0z9q400bac49g7i1g0rbu	2026-10-06	12756.5400	12957.0600	0.0000	0.0000	200.5200	0.0000	0.0000	0.0000	1
cmxg0zb1g00hhc49gogt3qn8c	cmxg0z9q400bac49g7i1g0rbu	2026-10-07	12957.0600	13065.1000	0.0000	0.0000	108.0400	0.0000	0.0000	0.0000	1
cmxg0zb2n00hmc49gb5lt1t8c	cmxg0z9q400bac49g7i1g0rbu	2026-10-12	13065.1000	13167.2400	0.0000	0.0000	102.1400	0.0000	0.0000	0.0000	1
cmxg0zb3n00hrc49genr2bpc5	cmxg0z9q400bac49g7i1g0rbu	2026-10-14	13167.2400	13134.5300	0.0000	0.0000	0.0000	32.7100	0.0000	0.0000	1
cmxg0zb4n00hwc49gbynvn8j8	cmxg0z9q400bac49g7i1g0rbu	2026-10-18	13134.5300	13010.2100	0.0000	0.0000	0.0000	124.3200	0.0000	0.0000	1
cmxg0zb5l00i1c49g6veimum5	cmxg0z9q400bac49g7i1g0rbu	2026-10-20	13010.2100	12837.3300	0.0000	0.0000	0.0000	172.8800	0.0000	0.0000	1
cmxg0zb6j00i6c49gkqapo3ii	cmxg0z9q400bac49g7i1g0rbu	2026-10-21	12837.3300	12815.4900	0.0000	0.0000	0.0000	21.8400	0.0000	0.0000	1
cmxg0zb7l00ibc49gmxmhqpow	cmxg0z9q400bac49g7i1g0rbu	2026-10-22	12815.4900	12744.9800	0.0000	0.0000	0.0000	70.5100	0.0000	0.0000	1
cmxg0zb8q00igc49gyecit7oi	cmxg0z9q400bac49g7i1g0rbu	2026-10-25	12744.9800	12779.5600	0.0000	0.0000	34.5800	0.0000	0.0000	0.0000	1
cmxg0zb9t00ilc49gjp43ukkq	cmxg0z9q400bac49g7i1g0rbu	2026-10-26	12779.5600	12845.7500	0.0000	0.0000	66.1900	0.0000	0.0000	0.0000	1
cmxg0zbb100iqc49g99b0jt0e	cmxg0z9q400bac49g7i1g0rbu	2026-10-27	12845.7500	12897.7900	0.0000	0.0000	52.0400	0.0000	0.0000	0.0000	1
cmxg0zbc600ivc49go8kjkzgk	cmxg0z9q400bac49g7i1g0rbu	2026-10-28	12897.7900	13018.5600	0.0000	0.0000	120.7700	0.0000	0.0000	0.0000	1
cmxg4rpck002mpl65mxlwi5eo	cmxg4rp1n002fpl65akvk61l0	2026-12-09	0.0000	100.0000	100.0000	0.0000	0.0000	0.0000	0.0000	0.0000	1
cmxg4v75f002opl5jgc3awfqj	cmxg4v6yx002hpl5jla1ftbgm	2026-12-09	0.0000	100.0000	100.0000	0.0000	0.0000	0.0000	0.0000	0.0000	1
cmxg4xdy3002opl5wc1jl152r	cmxg4xdqg002hpl5wbhsis45l	2026-12-09	0.0000	100.0000	100.0000	0.0000	0.0000	0.0000	0.0000	0.0000	1
cmxhzm89n005cqc565y8vfu1g	cmxg0z7hk000ec49gw00ker8c	2026-12-10	100834.0908	131734.7078	30900.6170	0.0000	0.0000	0.0000	0.0000	0.0000	18
cmxg0zc4100n3c49g2m2n583p	cmxg0z9q400bac49g7i1g0rbu	2026-10-30	13018.5600	13118.5600	0.0000	0.0000	0.0000	0.0000	100.0000	0.0000	1
cmxg0zc4100n4c49g4egho7vg	cmxg0z9q400bac49g7i1g0rbu	2026-11-01	13118.5600	15127.5900	2131.9500	0.0000	0.0000	122.9200	0.0000	0.0000	2
cmxg0zc4100n5c49gdu9528nn	cmxg0z9q400bac49g7i1g0rbu	2026-11-04	15127.5900	14990.9900	0.0000	0.0000	0.0000	136.6000	0.0000	0.0000	1
cmxg0zc4100n6c49gpvcm81p3	cmxg0z9q400bac49g7i1g0rbu	2026-11-05	14990.9900	15023.8600	0.0000	0.0000	32.8700	0.0000	0.0000	0.0000	1
cmxg0zc4100n7c49gdrdqtmbh	cmxg0z9q400bac49g7i1g0rbu	2026-11-08	15023.8600	14924.4500	0.0000	0.0000	0.0000	99.4100	0.0000	0.0000	1
cmxg0zc4100n8c49gzzah6ndw	cmxg0z9q400bac49g7i1g0rbu	2026-11-09	14924.4500	14904.5000	0.0000	0.0000	0.0000	19.9500	0.0000	0.0000	1
cmxg0zc4100n9c49gecyagdeq	cmxg0z9q400bac49g7i1g0rbu	2026-11-10	14904.5000	14880.2600	0.0000	0.0000	0.0000	24.2400	0.0000	0.0000	1
cmxg0zc4100nac49ga4slzbki	cmxg0z9q400bac49g7i1g0rbu	2026-11-12	14880.2600	14953.2600	0.0000	0.0000	73.0000	0.0000	0.0000	0.0000	1
cmxg0zc4100nbc49gjwabzwso	cmxg0z9q400bac49g7i1g0rbu	2026-11-15	14953.2600	14243.6900	0.0000	741.2600	31.6900	0.0000	0.0000	0.0000	2
cmxg0zc4100ncc49gy89cbzot	cmxg0z9q400bac49g7i1g0rbu	2026-11-17	14243.6900	14264.7000	0.0000	0.0000	21.0100	0.0000	0.0000	0.0000	1
cmxg0zc4100ndc49g1g4st8lt	cmxg0z9q400bac49g7i1g0rbu	2026-11-19	14264.7000	14200.3500	0.0000	0.0000	0.0000	49.3500	0.0000	15.0000	2
cmxg0zc4100nec49gy6us54ub	cmxg0z9q400bac49g7i1g0rbu	2026-11-22	14200.3500	14011.9300	0.0000	0.0000	0.0000	188.4200	0.0000	0.0000	1
cmxg0zc4100nfc49gq23oadma	cmxg0z9q400bac49g7i1g0rbu	2026-11-23	14011.9300	14089.2000	0.0000	0.0000	77.2700	0.0000	0.0000	0.0000	1
cmxg0zc4100ngc49ggekl8ujr	cmxg0z9q400bac49g7i1g0rbu	2026-11-24	14089.2000	14229.7900	0.0000	0.0000	140.5900	0.0000	0.0000	0.0000	1
cmxg0zc4100nhc49g5h5olt49	cmxg0z9q400bac49g7i1g0rbu	2026-11-25	14229.7900	14286.2900	0.0000	0.0000	56.5000	0.0000	0.0000	0.0000	1
cmxg0zc4100nic49gfzkrxj74	cmxg0z9q400bac49g7i1g0rbu	2026-11-26	14286.2900	14222.0500	0.0000	0.0000	0.0000	64.2400	0.0000	0.0000	1
cmxg0zc4100njc49gtg3g3yjx	cmxg0z9q400bac49g7i1g0rbu	2026-11-29	14222.0500	14133.0300	0.0000	0.0000	0.0000	89.0200	0.0000	0.0000	1
cmxg0zc4100nkc49g5qek3zec	cmxg0z9q400bac49g7i1g0rbu	2026-12-01	14133.0300	14008.2700	0.0000	0.0000	0.0000	124.7600	0.0000	0.0000	1
cmxg0zc4100nlc49g6opa5tn9	cmxg0z9q400bac49g7i1g0rbu	2026-12-03	14008.2700	14134.5300	0.0000	0.0000	126.2600	0.0000	0.0000	0.0000	1
cmxg0zc4100nmc49gy3rvg4zr	cmxg0z9q400bac49g7i1g0rbu	2026-12-06	14134.5300	14317.5900	0.0000	0.0000	183.0600	0.0000	0.0000	0.0000	1
cmxg0zc4100nnc49gpxprxv29	cmxg0z9q400bac49g7i1g0rbu	2026-12-07	14317.5900	14461.5200	0.0000	0.0000	143.9300	0.0000	0.0000	0.0000	1
cmxg0zc4100noc49g597qrfu6	cmxg0z9q400bac49g7i1g0rbu	2026-12-08	14461.5200	14508.5200	0.0000	0.0000	64.3400	17.3400	0.0000	0.0000	2
cmxg0zc4100npc49g9wjqaslb	cmxg0z9q400bac49g7i1g0rbu	2026-12-09	14508.5200	14608.7200	0.0000	0.0000	145.4400	45.2400	0.0000	0.0000	2
cmxg0zc6600o5c49gpl77395j	cmxg0zc5c00o2c49gsahjcc90	2026-07-12	0.0000	48000.0000	0.0000	0.0000	0.0000	0.0000	48000.0000	0.0000	1
cmxg0zc6z00oac49gwuc3etsf	cmxg0zc5c00o2c49gsahjcc90	2026-07-13	48000.0000	47597.7800	0.0000	0.0000	0.0000	402.2200	0.0000	0.0000	1
cmxg0zc8q00okc49gqbtdlwjd	cmxg0zc5c00o2c49gsahjcc90	2026-07-16	47597.7800	45832.8600	0.0000	1073.6500	0.0000	691.2700	0.0000	0.0000	2
cmxg0zc9h00opc49gh36j0dlj	cmxg0zc5c00o2c49gsahjcc90	2026-07-20	45832.8600	44979.5500	0.0000	0.0000	0.0000	853.3100	0.0000	0.0000	1
cmxg0zcaa00ouc49gfw48ckmy	cmxg0zc5c00o2c49gsahjcc90	2026-07-22	44979.5500	45615.2900	0.0000	0.0000	635.7400	0.0000	0.0000	0.0000	1
cmxg0zcb300ozc49gmuddblj3	cmxg0zc5c00o2c49gsahjcc90	2026-07-23	45615.2900	46420.9600	0.0000	0.0000	805.6700	0.0000	0.0000	0.0000	1
cmxg0zcc600p4c49gkrkb20gp	cmxg0zc5c00o2c49gsahjcc90	2026-07-26	46420.9600	46626.9400	0.0000	0.0000	205.9800	0.0000	0.0000	0.0000	1
cmxg0zcdc00p9c49gzxqcrqpl	cmxg0zc5c00o2c49gsahjcc90	2026-07-28	46626.9400	46835.3400	0.0000	0.0000	208.4000	0.0000	0.0000	0.0000	1
cmxg0zceg00pec49gue3kwbfj	cmxg0zc5c00o2c49gsahjcc90	2026-07-29	46835.3400	47331.8700	0.0000	0.0000	496.5300	0.0000	0.0000	0.0000	1
cmxg0zcfc00pjc49gu0p6oyms	cmxg0zc5c00o2c49gsahjcc90	2026-07-30	47331.8700	46715.5400	0.0000	0.0000	0.0000	616.3300	0.0000	0.0000	1
cmxg0zcha00ptc49g9dcv14go	cmxg0zc5c00o2c49gsahjcc90	2026-08-02	46715.5400	45020.9300	0.0000	1356.8800	0.0000	337.7300	0.0000	0.0000	2
cmxg0zci200pyc49gnkkfi39s	cmxg0zc5c00o2c49gsahjcc90	2026-08-03	45020.9300	44700.1800	0.0000	0.0000	0.0000	320.7500	0.0000	0.0000	1
cmxg0zciv00q3c49g30a6jbnm	cmxg0zc5c00o2c49gsahjcc90	2026-08-04	44700.1800	44180.0600	0.0000	0.0000	0.0000	520.1200	0.0000	0.0000	1
cmxg0zcjm00q8c49gc4r7bdb8	cmxg0zc5c00o2c49gsahjcc90	2026-08-10	44180.0600	45001.5500	0.0000	0.0000	821.4900	0.0000	0.0000	0.0000	1
cmxg0zcl800qic49g6shbf9zr	cmxg0zc5c00o2c49gsahjcc90	2026-08-12	45001.5500	48807.7900	4088.4600	0.0000	0.0000	282.2200	0.0000	0.0000	2
cmxg0zcm200qnc49g37k0840h	cmxg0zc5c00o2c49gsahjcc90	2026-08-18	48807.7900	48388.9800	0.0000	0.0000	0.0000	418.8100	0.0000	0.0000	1
cmxg0zcn000qsc49gui1vdqt9	cmxg0zc5c00o2c49gsahjcc90	2026-08-19	48388.9800	49113.4300	0.0000	0.0000	724.4500	0.0000	0.0000	0.0000	1
cmxg0zcnu00qxc49gsa0nqq6o	cmxg0zc5c00o2c49gsahjcc90	2026-08-23	49113.4300	49281.8800	0.0000	0.0000	168.4500	0.0000	0.0000	0.0000	1
cmxg0zcon00r2c49g495gnh7r	cmxg0zc5c00o2c49gsahjcc90	2026-08-24	49281.8800	49926.6400	0.0000	0.0000	644.7600	0.0000	0.0000	0.0000	1
cmxg0zcpe00r7c49gq5yizcer	cmxg0zc5c00o2c49gsahjcc90	2026-08-25	49926.6400	49100.4300	0.0000	0.0000	0.0000	826.2100	0.0000	0.0000	1
cmxg0zcq600rcc49g6xeerzqh	cmxg0zc5c00o2c49gsahjcc90	2026-08-26	49100.4300	49344.5100	0.0000	0.0000	244.0800	0.0000	0.0000	0.0000	1
cmxg0zcqy00rhc49gy61pl0h6	cmxg0zc5c00o2c49gsahjcc90	2026-08-27	49344.5100	50121.3100	0.0000	0.0000	776.8000	0.0000	0.0000	0.0000	1
cmxg0zcru00rmc49g63hvfrf3	cmxg0zc5c00o2c49gsahjcc90	2026-08-30	50121.3100	50488.0800	0.0000	0.0000	366.7700	0.0000	0.0000	0.0000	1
cmxg0zcsm00rrc49gojwrjlw5	cmxg0zc5c00o2c49gsahjcc90	2026-09-03	50488.0800	50480.0000	0.0000	0.0000	0.0000	0.0000	0.0000	8.0800	1
cmxg4vul4002opl5jv3ljib0n	cmxg4vue0002hpl5j08z4wfs2	2026-12-09	0.0000	100.0000	100.0000	0.0000	0.0000	0.0000	0.0000	0.0000	1
cmxg0zcu800s1c49gi26dmgqb	cmxg0zc5c00o2c49gsahjcc90	2026-09-06	50480.0000	56823.9800	6275.3900	0.0000	68.5900	0.0000	0.0000	0.0000	2
cmxg0zcv000s6c49g2g5d2kl6	cmxg0zc5c00o2c49gsahjcc90	2026-09-07	56823.9800	56676.5600	0.0000	0.0000	0.0000	147.4200	0.0000	0.0000	1
cmxg0zcwx00sgc49g9edawymf	cmxg0zc5c00o2c49gsahjcc90	2026-09-08	56676.5600	56928.2000	0.0000	0.0000	264.5100	0.0000	0.0000	12.8700	2
cmxg0zcxx00slc49g9m86qgy6	cmxg0zc5c00o2c49gsahjcc90	2026-09-13	56928.2000	57002.8600	0.0000	0.0000	74.6600	0.0000	0.0000	0.0000	1
cmxg0zcyq00sqc49gpdp1uu5g	cmxg0zc5c00o2c49gsahjcc90	2026-09-14	57002.8600	56703.9400	0.0000	0.0000	0.0000	298.9200	0.0000	0.0000	1
cmxg0zd1400t5c49g4n8kx5f0	cmxg0zc5c00o2c49gsahjcc90	2026-09-16	56703.9400	53575.1100	0.0000	3622.4700	512.9000	0.0000	0.0000	19.2600	3
cmxg0zd3k00tkc49gkvynmsmn	cmxg0zc5c00o2c49gsahjcc90	2026-09-17	53575.1100	51383.5200	0.0000	2713.4300	536.2800	0.0000	0.0000	14.4400	3
cmxg0zd4e00tpc49gc6zhd2up	cmxg0zc5c00o2c49gsahjcc90	2026-09-20	51383.5200	52147.8600	0.0000	0.0000	764.3400	0.0000	0.0000	0.0000	1
cmxg0zd5900tuc49gsfgxtgyl	cmxg0zc5c00o2c49gsahjcc90	2026-09-21	52147.8600	55228.4100	3080.5500	0.0000	0.0000	0.0000	0.0000	0.0000	1
cmxg0zd6300tzc49g5fxhmczj	cmxg0zc5c00o2c49gsahjcc90	2026-09-22	55228.4100	54720.1100	0.0000	0.0000	0.0000	508.3000	0.0000	0.0000	1
cmxg0zd6w00u4c49g6agfm0v8	cmxg0zc5c00o2c49gsahjcc90	2026-09-23	54720.1100	54857.5200	0.0000	0.0000	137.4100	0.0000	0.0000	0.0000	1
cmxg0zd7o00u9c49gnx4b2rmi	cmxg0zc5c00o2c49gsahjcc90	2026-09-27	54857.5200	55713.6400	0.0000	0.0000	856.1200	0.0000	0.0000	0.0000	1
cmxg0zd8f00uec49gfpxb29ca	cmxg0zc5c00o2c49gsahjcc90	2026-09-28	55713.6400	56174.2400	0.0000	0.0000	460.6000	0.0000	0.0000	0.0000	1
cmxg0zd9500ujc49gu9kbfp48	cmxg0zc5c00o2c49gsahjcc90	2026-09-30	56174.2400	56827.6000	0.0000	0.0000	653.3600	0.0000	0.0000	0.0000	1
cmxg0zda000uoc49gfmfcsxju	cmxg0zc5c00o2c49gsahjcc90	2026-10-01	56827.6000	57464.8100	0.0000	0.0000	637.2100	0.0000	0.0000	0.0000	1
cmxg0zdat00utc49gen4nbg8o	cmxg0zc5c00o2c49gsahjcc90	2026-10-04	57464.8100	57996.6700	0.0000	0.0000	531.8600	0.0000	0.0000	0.0000	1
cmxg0zdbo00uyc49gvwv8xaqb	cmxg0zc5c00o2c49gsahjcc90	2026-10-07	57996.6700	58286.5100	0.0000	0.0000	289.8400	0.0000	0.0000	0.0000	1
cmxg0zdd200v3c49g882d38ua	cmxg0zc5c00o2c49gsahjcc90	2026-10-08	58286.5100	59071.2600	0.0000	0.0000	784.7500	0.0000	0.0000	0.0000	1
cmxg0zdeg00v8c49gdn0870ip	cmxg0zc5c00o2c49gsahjcc90	2026-10-11	59071.2600	59494.4900	0.0000	0.0000	423.2300	0.0000	0.0000	0.0000	1
cmxg0zdfl00vdc49g79st74yd	cmxg0zc5c00o2c49gsahjcc90	2026-10-12	59494.4900	60259.9600	0.0000	0.0000	765.4700	0.0000	0.0000	0.0000	1
cmxg0zdgy00vic49gngzkbfta	cmxg0zc5c00o2c49gsahjcc90	2026-10-13	60259.9600	60725.3400	0.0000	0.0000	465.3800	0.0000	0.0000	0.0000	1
cmxg0zdhy00vnc49g4y4s8oxc	cmxg0zc5c00o2c49gsahjcc90	2026-10-14	60725.3400	59954.3400	0.0000	0.0000	0.0000	771.0000	0.0000	0.0000	1
cmxg0zdk200vxc49gsebi18fn	cmxg0zc5c00o2c49gsahjcc90	2026-10-15	59954.3400	64417.5200	4807.0700	0.0000	0.0000	343.8900	0.0000	0.0000	2
cmxg0zdkw00w2c49gr9rbdsbd	cmxg0zc5c00o2c49gsahjcc90	2026-10-18	64417.5200	64116.9200	0.0000	0.0000	0.0000	300.6000	0.0000	0.0000	1
cmxg0zdlp00w7c49gjbxtmgja	cmxg0zc5c00o2c49gsahjcc90	2026-10-19	64116.9200	64409.3300	0.0000	0.0000	292.4100	0.0000	0.0000	0.0000	1
cmxg0zdmj00wcc49gtfj65b8b	cmxg0zc5c00o2c49gsahjcc90	2026-10-20	64409.3300	64646.4100	0.0000	0.0000	237.0800	0.0000	0.0000	0.0000	1
cmxg0zdnm00whc49gbdu5bzi5	cmxg0zc5c00o2c49gsahjcc90	2026-10-21	64646.4100	64017.7800	0.0000	0.0000	0.0000	628.6300	0.0000	0.0000	1
cmxg0zdom00wmc49g14lwb221	cmxg0zc5c00o2c49gsahjcc90	2026-10-22	64017.7800	63339.9400	0.0000	0.0000	0.0000	677.8400	0.0000	0.0000	1
cmxg5jskg002gpn56bbb6rb15	cmxg5d6cl002hpn66j201nxs0	2026-12-09	0.0000	300.0000	300.0000	0.0000	0.0000	0.0000	0.0000	0.0000	3
cmxg0zdqw00wwc49g48f4i5fu	cmxg0zc5c00o2c49gsahjcc90	2026-10-25	63339.9400	70844.7700	7614.4900	0.0000	0.0000	109.6600	0.0000	0.0000	2
cmxg0zdrq00x1c49g5pc16lmr	cmxg0zc5c00o2c49gsahjcc90	2026-10-26	70844.7700	71464.2000	0.0000	0.0000	619.4300	0.0000	0.0000	0.0000	1
cmxg0zdtg00xbc49gtslqyzrz	cmxg0zc5c00o2c49gsahjcc90	2026-10-27	71464.2000	68184.7500	0.0000	3129.7000	0.0000	149.7500	0.0000	0.0000	2
cmxg0zduc00xgc49gb63v588u	cmxg0zc5c00o2c49gsahjcc90	2026-10-29	68184.7500	68797.9400	0.0000	0.0000	613.1900	0.0000	0.0000	0.0000	1
cmxhzm7mj004kqc56w2qtrrq9	cmxg5d6cl002hpn66j201nxs0	2026-12-10	300.0000	800.0000	500.0000	0.0000	0.0000	0.0000	0.0000	0.0000	5
cmxg4tjce002opl5j3du3wbgb	cmxg4tj5e002hpl5ju87j03zu	2026-12-09	0.0000	100.0000	100.0000	0.0000	0.0000	0.0000	0.0000	0.0000	1
cmxg4xzvi002opl5jui128wff	cmxg4xzo8002hpl5jzsxps9ty	2026-12-09	0.0000	100.0000	100.0000	0.0000	0.0000	0.0000	0.0000	0.0000	1
cmxg5jt0e0033pn562dw8p2ii	cmxg0z7hk000ec49gw00ker8c	2026-12-09	25782.9800	100834.0908	74701.4808	0.0000	416.9600	67.3300	0.0000	0.0000	45
cmxg0zem1011mc49g9azozdd7	cmxg0zc5c00o2c49gsahjcc90	2026-10-30	68797.9400	68897.9400	0.0000	0.0000	0.0000	0.0000	100.0000	0.0000	1
cmxg0zem1011nc49g2icuzew9	cmxg0zc5c00o2c49gsahjcc90	2026-11-01	68897.9400	69027.9600	0.0000	0.0000	130.0200	0.0000	0.0000	0.0000	1
cmxg0zem1011oc49gjrc5wih4	cmxg0zc5c00o2c49gsahjcc90	2026-11-02	69027.9600	68587.5000	0.0000	0.0000	0.0000	440.4600	0.0000	0.0000	1
cmxg0zem1011pc49graxhxe31	cmxg0zc5c00o2c49gsahjcc90	2026-11-03	68587.5000	69127.2700	0.0000	0.0000	539.7700	0.0000	0.0000	0.0000	1
cmxg0zem1011qc49g0eppv2cj	cmxg0zc5c00o2c49gsahjcc90	2026-11-05	69127.2700	70520.5700	2128.0800	0.0000	0.0000	734.7800	0.0000	0.0000	2
cmxg0zem1011rc49gwb91mtlt	cmxg0zc5c00o2c49gsahjcc90	2026-11-08	70520.5700	70339.6900	0.0000	0.0000	0.0000	180.8800	0.0000	0.0000	1
cmxg0zem2011sc49gpl3ngh4f	cmxg0zc5c00o2c49gsahjcc90	2026-11-10	70339.6900	70106.3300	0.0000	0.0000	0.0000	233.3600	0.0000	0.0000	1
cmxg0zem2011tc49g0swa4e95	cmxg0zc5c00o2c49gsahjcc90	2026-11-11	70106.3300	70776.2300	0.0000	0.0000	669.9000	0.0000	0.0000	0.0000	1
cmxg0zem2011uc49g9vz4k6sq	cmxg0zc5c00o2c49gsahjcc90	2026-11-12	70776.2300	71615.3800	0.0000	0.0000	839.1500	0.0000	0.0000	0.0000	1
cmxg0zem2011vc49gnbxbjgmu	cmxg0zc5c00o2c49gsahjcc90	2026-11-15	71615.3800	71739.8700	0.0000	0.0000	124.4900	0.0000	0.0000	0.0000	1
cmxg0zem2011wc49gnjhdebjn	cmxg0zc5c00o2c49gsahjcc90	2026-11-17	71739.8700	71523.7600	0.0000	0.0000	0.0000	216.1100	0.0000	0.0000	1
cmxg0zem2011xc49gg54ms3ti	cmxg0zc5c00o2c49gsahjcc90	2026-11-19	71523.7600	72154.1000	0.0000	0.0000	645.3400	0.0000	0.0000	15.0000	2
cmxg0zem2011yc49g6iu18ywp	cmxg0zc5c00o2c49gsahjcc90	2026-11-22	72154.1000	72363.6700	0.0000	0.0000	209.5700	0.0000	0.0000	0.0000	1
cmxg0zem2011zc49goqmqi3rk	cmxg0zc5c00o2c49gsahjcc90	2026-11-24	72363.6700	72596.4700	0.0000	0.0000	232.8000	0.0000	0.0000	0.0000	1
cmxg0zem20120c49gw28v9fq4	cmxg0zc5c00o2c49gsahjcc90	2026-11-25	72596.4700	73159.4200	0.0000	0.0000	562.9500	0.0000	0.0000	0.0000	1
cmxg0zem20121c49gerv40m5i	cmxg0zc5c00o2c49gsahjcc90	2026-11-29	73159.4200	72474.4800	0.0000	0.0000	0.0000	684.9400	0.0000	0.0000	1
cmxg0zem20122c49g6ctg2c8t	cmxg0zc5c00o2c49gsahjcc90	2026-12-01	72474.4800	72286.1900	0.0000	0.0000	0.0000	188.2900	0.0000	0.0000	1
cmxg0zem20123c49gb533hhlx	cmxg0zc5c00o2c49gsahjcc90	2026-12-02	72286.1900	71601.3800	0.0000	0.0000	0.0000	684.8100	0.0000	0.0000	1
cmxg0zem20124c49ghyvr8hjj	cmxg0zc5c00o2c49gsahjcc90	2026-12-03	71601.3800	71505.1200	0.0000	0.0000	0.0000	96.2600	0.0000	0.0000	1
cmxg0zem20125c49g1y4vssm6	cmxg0zc5c00o2c49gsahjcc90	2026-12-07	71505.1200	72206.2900	0.0000	0.0000	701.1700	0.0000	0.0000	0.0000	1
cmxg0zem20126c49ge6zw0gd8	cmxg0zc5c00o2c49gsahjcc90	2026-12-08	72206.2900	78231.5700	8851.4400	3414.1300	744.7800	156.8100	0.0000	0.0000	4
cmxg0zem20127c49gf7e0wo4b	cmxg0zc5c00o2c49gsahjcc90	2026-12-09	78231.5700	78420.0400	0.0000	0.0000	404.5500	216.0800	0.0000	0.0000	2
\.


--
-- Data for Name: Article; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."Article" (id, slug, kind, category, "titleAr", "titleEn", "excerptAr", "excerptEn", "bodyAr", "bodyEn", "imageUrl", "videoUrl", "sourceUrl", "publishedAt", "isPublished", "sortOrder") FROM stdin;
cmxg0zen6012gc49gyucp2wwe	what-is-trading	EDUCATION	basics	ما هو التداول عبر الإنترنت؟	What is online trading?	مقدمة مبسطة عن شراء الأدوات المالية وبيعها عبر الإنترنت.	A simple introduction to buying and selling financial instruments online.	التداول عبر الإنترنت هو شراء الأدوات المالية وبيعها من خلال منصة إلكترونية.\n\n## الأسواق الرئيسية\n- العملات (الفوركس)\n- المؤشرات\n- السلع والمعادن\n- الأسهم\n\n## قبل أن تبدأ\nافهم المنتج والتكاليف والمخاطر، وابدأ بمبالغ تستطيع تحمل خسارتها.	Online trading means buying and selling financial instruments through an electronic platform.\n\n## Main markets\n- Currencies (forex)\n- Indices\n- Commodities and metals\n- Shares\n\n## Before you start\nUnderstand the product, its costs and its risks, and start with amounts you can afford to lose.	/assets/education/basics.svg	\N	\N	2026-12-09 11:08:57.954	t	1
cmxg0zen6012hc49gsnkzx7mu	market-analysis	EDUCATION	analysis	التحليل الأساسي والفني	Fundamental and technical analysis	طريقتان رئيسيتان لفهم حركة الأسعار.	Two main ways to understand price movements.	## التحليل الأساسي\nيدرس العوامل الاقتصادية مثل أسعار الفائدة والتضخم ونتائج الشركات.\n\n## التحليل الفني\nيدرس حركة السعر السابقة عبر الرسوم البيانية والمؤشرات للبحث عن أنماط متكررة.\n\nلا تضمن أي طريقة نتائج مؤكدة.	## Fundamental analysis\nStudies economic factors such as interest rates, inflation and company results.\n\n## Technical analysis\nStudies past price movement through charts and indicators, looking for recurring patterns.\n\nNeither method guarantees results.	/assets/education/analysis.svg	\N	\N	2026-12-09 11:08:57.954	t	2
cmxg0zen6012ic49gig6f3rdc	reading-charts	EDUCATION	charts	قراءة الرسوم البيانية والشموع اليابانية	Reading charts and candlesticks	كيف تقرأ سعر الافتتاح والإغلاق والأعلى والأدنى.	How to read open, close, high and low.	تعرض الشمعة اليابانية أربعة أسعار لفترة زمنية: الافتتاح والإغلاق والأعلى والأدنى.\n\n- جسم الشمعة: بين الافتتاح والإغلاق\n- الظلال: أعلى وأدنى سعر\n\nاختيار الإطار الزمني يغيّر الصورة كثيرًا، لذا قارن بين أكثر من إطار.	A candlestick shows four prices for a period: open, close, high and low.\n\n- The body: between open and close\n- The wicks: the highest and lowest price\n\nThe timeframe changes the picture a lot, so compare more than one.	/assets/education/charts.svg	\N	\N	2026-12-09 11:08:57.954	t	3
cmxg0zen6012jc49gsvipvkte	risk-management	EDUCATION	risk	أساسيات إدارة المخاطر	Risk management basics	حجم الصفقة وأوامر وقف الخسارة والرافعة المالية.	Position size, stop-loss orders and leverage.	## حجم الصفقة\nحدد نسبة صغيرة من رأس المال للمخاطرة في كل صفقة.\n\n## وقف الخسارة\nأمر يغلق الصفقة عند سعر محدد للحد من الخسارة، وقد لا يُنفذ بالسعر نفسه في الأسواق السريعة.\n\n## الرافعة المالية\nتضخم الأرباح والخسائر معًا، وقد تؤدي إلى خسارة سريعة لرأس المال.	## Position size\nRisk only a small share of your capital on each trade.\n\n## Stop-loss\nAn order that closes a position at a set price to limit losses; in fast markets it may not fill at that exact price.\n\n## Leverage\nIt magnifies both gains and losses and can lead to a rapid loss of capital.	/assets/education/risk.svg	\N	\N	2026-12-09 11:08:57.954	t	4
cmxg0zen6012kc49gglf5up6i	financial-terms	EDUCATION	glossary	مصطلحات مالية أساسية	Essential financial terms	فرق السعر، الهامش، النقطة، وغيرها.	Spread, margin, pip and more.	- فرق السعر (Spread): الفرق بين سعر البيع وسعر الشراء.\n- الهامش (Margin): المبلغ المطلوب لفتح صفقة برافعة مالية.\n- النقطة (Pip): أصغر وحدة تغيير معتادة في سعر زوج العملات.\n- العقد مقابل الفروقات (CFD): عقد على فرق السعر دون امتلاك الأصل.	- Spread: the difference between the buy and sell price.\n- Margin: the amount needed to open a leveraged position.\n- Pip: the usual smallest price change of a currency pair.\n- Contract for difference (CFD): a contract on the price difference without owning the asset.	/assets/education/glossary.svg	\N	\N	2026-12-09 11:08:57.954	t	5
\.


--
-- Data for Name: AuditLog; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."AuditLog" (id, "actorId", "actorEmail", action, "entityType", "entityId", before, after, reason, ip, "userAgent", "relatedIds", "createdAt") FROM stdin;
cmxg4rjb2001lpl655rtces1i	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-09 12:54:49.215
cmxg4rkao001spl6502e5rye9	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxg4rka6001rpl657snquax6	\N	{"id": "cmxg4rka6001rpl657snquax6", "seq": "250", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:54:50.478Z", "direction": "CREDIT", "reference": "TX-20261209-FO2AMRX", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:54:50.380Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "fad869d2-57b1-4b84-8a6b-e97bca3e2277", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:54:50.496
cmxg4rkif001tpl65e8qnm8er	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxg4rka6001rpl657snquax6	{"id": "cmxg4rka6001rpl657snquax6", "seq": "250", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:54:50.478Z", "direction": "CREDIT", "reference": "TX-20261209-FO2AMRX", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:54:50.380Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "fad869d2-57b1-4b84-8a6b-e97bca3e2277", "rejectionReason": null, "externalReference": null}	{"id": "cmxg4rka6001rpl657snquax6", "seq": "250", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:54:50.735Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:54:50.478Z", "direction": "CREDIT", "reference": "TX-20261209-FO2AMRX", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:54:50.380Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "fad869d2-57b1-4b84-8a6b-e97bca3e2277", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:54:50.776
cmxg4rlcp001zpl657ydniayd	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4rlc8001ypl655tlpzx7c	\N	{"id": "cmxg4rlc8001ypl655tlpzx7c", "seq": "251", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:54:51.847Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:54:51.848Z", "direction": "CREDIT", "reference": "TX-20261209-OUUVNI5", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:54:51.764Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:54:51.865
cmxg4rlhs0027pl65bnc36xo3	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxg4rlhj0024pl65315cmp8q	{"id": "cmxg4rlc8001ypl655tlpzx7c", "seq": "251", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:54:51.847Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:54:51.848Z", "direction": "CREDIT", "reference": "TX-20261209-OUUVNI5", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:54:51.764Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxg4rlhj0024pl65315cmp8q", "seq": "252", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:54:52.038Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:54:52.039Z", "direction": "DEBIT", "reference": "RV-20261209-0ITBJTD", "relatedId": "cmxg4rlc8001ypl655tlpzx7c", "adminNotes": null, "occurredAt": "2026-12-09T12:54:52.038Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261209-OUUVNI5: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxg4rlc8001ypl655tlpzx7c,cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:54:52.049
cmxg4rp1r002gpl6561161b57	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.created	User	cmxg4rp17002cpl6588y18mqi	\N	{"email": "api-test-1796820896540@example.test", "account": "FCP-74638596", "fullName": "API Test Client"}	\N	172.23.0.1	node	{cmxg4rp1n002fpl65akvk61l0}	2026-12-09 12:54:56.655
cmxg4rpbr002lpl65otexiy6q	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4rpbi002kpl65ixftxkc8	\N	{"id": "cmxg4rpbi002kpl65ixftxkc8", "seq": "253", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:54:57.005Z", "accountId": "cmxg4rp1n002fpl65akvk61l0", "createdAt": "2026-12-09T12:54:57.006Z", "direction": "CREDIT", "reference": "TX-20261209-LSFQAW4", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:54:56.895Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-TEST-1"}	\N	172.23.0.1	node	{cmxg4rp1n002fpl65akvk61l0}	2026-12-09 12:54:57.015
cmxg4rsgu002tpl65w579urv2	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxg4rsfe002qpl654rpxd2se	\N	{"id": "cmxg4rsfe002qpl654rpxd2se", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:01.034Z", "reference": "DR-20261209-PVVVM8I", "updatedAt": "2026-12-09T12:55:01.034Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 12:55:01.086
cmxg4rspz002ypl650t1p9efk	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxg4rsfe002qpl654rpxd2se	{"id": "cmxg4rsfe002qpl654rpxd2se", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:01.034Z", "reference": "DR-20261209-PVVVM8I", "updatedAt": "2026-12-09T12:55:01.034Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 12:55:01.416
cmxg4rstb0033pl65np1yfhs5	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxg4rsfe002qpl654rpxd2se	{"id": "cmxg4rsfe002qpl654rpxd2se", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:01.034Z", "reference": "DR-20261209-PVVVM8I", "updatedAt": "2026-12-09T12:55:01.389Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 12:55:01.535
cmxg4rsxb0038pl655urcn0cz	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4rsx10037pl65wpy7257a	\N	{"id": "cmxg4rsx10037pl65wpy7257a", "seq": "254", "type": "DEPOSIT", "amount": "300", "isDemo": true, "source": "DEPOSIT_REQUEST", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:55:01.668Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:01.670Z", "direction": "CREDIT", "reference": "TX-20261209-I2I7ADR", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:55:01.646Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Deposit request DR-20261209-PVVVM8I", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "req:cmxg4rsfe002qpl654rpxd2se", "rejectionReason": null, "externalReference": "DEMO-BANK-1"}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:55:01.679
cmxg4rszg003gpl65tp5qolj4	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.executed	DepositRequest	cmxg4rsfe002qpl654rpxd2se	{"id": "cmxg4rsfe002qpl654rpxd2se", "amount": "300", "status": "APPROVED", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:01.034Z", "reference": "DR-20261209-PVVVM8I", "updatedAt": "2026-12-09T12:55:01.517Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"txStatus": "POSTED", "completedTxId": "cmxg4rsx10037pl65wpy7257a"}	\N	172.23.0.1	node	{cmxg4rsx10037pl65wpy7257a}	2026-12-09 12:55:01.756
cmxg4rt5x003hpl65v4qkv651	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 358396", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-09 12:55:01.989
cmxg4rtda003ipl655cwwdnda	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 358396", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-09 12:55:02.254
cmxg4s7iw004ypl65bud1qv4h	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxg4s7in004xpl6592p3hd2v	\N	{"id": "cmxg4s7in004xpl6592p3hd2v", "seq": "255", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:20.591Z", "direction": "CREDIT", "reference": "TX-20261209-EIGRXGS", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:55:20.524Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "36b7c783-60e8-451b-b1a8-c09a5bb8fae3", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:55:20.601
cmxg4s7nv004zpl65sc0d6th5	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxg4s7in004xpl6592p3hd2v	{"id": "cmxg4s7in004xpl6592p3hd2v", "seq": "255", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:20.591Z", "direction": "CREDIT", "reference": "TX-20261209-EIGRXGS", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:55:20.524Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "36b7c783-60e8-451b-b1a8-c09a5bb8fae3", "rejectionReason": null, "externalReference": null}	{"id": "cmxg4s7in004xpl6592p3hd2v", "seq": "255", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:55:20.768Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:20.591Z", "direction": "CREDIT", "reference": "TX-20261209-EIGRXGS", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:55:20.524Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "36b7c783-60e8-451b-b1a8-c09a5bb8fae3", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:55:20.779
cmxg4s7sa0055pl65f9vgkuo4	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4s7s50054pl65kty8o6lv	\N	{"id": "cmxg4s7s50054pl65kty8o6lv", "seq": "256", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:55:20.931Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:20.933Z", "direction": "CREDIT", "reference": "TX-20261209-PL3SSU9", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:55:20.881Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:55:20.939
cmxg4scbh005mpl65v4ysupo5	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.created	User	cmxg4scb3005ipl65sdfgrs61	\N	{"email": "api-test-1796820926692@example.test", "account": "FCP-25926575", "fullName": "API Test Client"}	\N	172.23.0.1	node	{cmxg4scbe005lpl657hlaiqod}	2026-12-09 12:55:26.813
cmxg4vv6z0030pl5jiajenw9n	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxg4vv3v002spl5j8nmemtf2	{"id": "cmxg4vv3v002spl5j8nmemtf2", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:11.131Z", "reference": "DR-20261209-RL90EEO", "updatedAt": "2026-12-09T12:58:11.131Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 12:58:11.243
cmxg4s7y7005dpl65nkzs7nkd	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxg4s7xu005apl6541w4j9po	{"id": "cmxg4s7s50054pl65kty8o6lv", "seq": "256", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:55:20.931Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:20.933Z", "direction": "CREDIT", "reference": "TX-20261209-PL3SSU9", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:55:20.881Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxg4s7xu005apl6541w4j9po", "seq": "257", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:55:21.137Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:21.138Z", "direction": "DEBIT", "reference": "RV-20261209-KPKDEX9", "relatedId": "cmxg4s7s50054pl65kty8o6lv", "adminNotes": null, "occurredAt": "2026-12-09T12:55:21.137Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261209-PL3SSU9: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxg4s7s50054pl65kty8o6lv,cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:55:21.151
cmxg4sd3r005zpl65n87tawdp	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxg4sd3h005wpl65loewayb1	\N	{"id": "cmxg4sd3h005wpl65loewayb1", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:27.821Z", "reference": "DR-20261209-DHBFMNA", "updatedAt": "2026-12-09T12:55:27.821Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 12:55:27.832
cmxg4sd6j0064pl656086b2if	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxg4sd3h005wpl65loewayb1	{"id": "cmxg4sd3h005wpl65loewayb1", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:27.821Z", "reference": "DR-20261209-DHBFMNA", "updatedAt": "2026-12-09T12:55:27.821Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 12:55:27.931
cmxg4sd7k0069pl65jup65iau	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxg4sd3h005wpl65loewayb1	{"id": "cmxg4sd3h005wpl65loewayb1", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:55:27.821Z", "reference": "DR-20261209-DHBFMNA", "updatedAt": "2026-12-09T12:55:27.925Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 12:55:27.968
cmxg4sdbh006epl65vlix3tft	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 770e34", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-09 12:55:28.109
cmxg4sch9005rpl65nwqmt84n	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4sch1005qpl65k0vy8gpp	\N	{"id": "cmxg4sch1005qpl65k0vy8gpp", "seq": "258", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:55:27.012Z", "accountId": "cmxg4scbe005lpl657hlaiqod", "createdAt": "2026-12-09T12:55:27.013Z", "direction": "CREDIT", "reference": "TX-20261209-LZHQJDL", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:55:26.931Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-TEST-1"}	\N	172.23.0.1	node	{cmxg4scbe005lpl657hlaiqod}	2026-12-09 12:55:27.022
cmxg4sdfn006fpl65wgqc3h7q	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 770e34", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-09 12:55:28.26
cmxg4td0x001npl5jhf5gts7c	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-09 12:56:14.385
cmxg4tf89001upl5jogtf4j4c	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxg4tf7x001tpl5js6pkv7cj	\N	{"id": "cmxg4tf7x001tpl5js6pkv7cj", "seq": "260", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:56:17.229Z", "direction": "CREDIT", "reference": "TX-20261209-OBNU1NL", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:56:17.117Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "bd2fd962-c4da-4e82-8ea6-c12c7cfe1d29", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:56:17.241
cmxg4tffr001vpl5j2ncgc0ki	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxg4tf7x001tpl5js6pkv7cj	{"id": "cmxg4tf7x001tpl5js6pkv7cj", "seq": "260", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:56:17.229Z", "direction": "CREDIT", "reference": "TX-20261209-OBNU1NL", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:56:17.117Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "bd2fd962-c4da-4e82-8ea6-c12c7cfe1d29", "rejectionReason": null, "externalReference": null}	{"id": "cmxg4tf7x001tpl5js6pkv7cj", "seq": "260", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:56:17.492Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:56:17.229Z", "direction": "CREDIT", "reference": "TX-20261209-OBNU1NL", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:56:17.117Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "bd2fd962-c4da-4e82-8ea6-c12c7cfe1d29", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:56:17.512
cmxg4tfyo0021pl5jurncaj9y	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4tfyh0020pl5jj9l28470	\N	{"id": "cmxg4tfyh0020pl5jj9l28470", "seq": "261", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:56:18.184Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:56:18.185Z", "direction": "CREDIT", "reference": "TX-20261209-E20NQVP", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:56:18.131Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:56:18.192
cmxg4tg490029pl5jt0yukkek	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxg4tg3y0026pl5j8oy50aaz	{"id": "cmxg4tfyh0020pl5jj9l28470", "seq": "261", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:56:18.184Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:56:18.185Z", "direction": "CREDIT", "reference": "TX-20261209-E20NQVP", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:56:18.131Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxg4tg3y0026pl5j8oy50aaz", "seq": "262", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:56:18.381Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:56:18.382Z", "direction": "DEBIT", "reference": "RV-20261209-EOXHULZ", "relatedId": "cmxg4tfyh0020pl5jj9l28470", "adminNotes": null, "occurredAt": "2026-12-09T12:56:18.381Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261209-E20NQVP: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxg4tfyh0020pl5jj9l28470,cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:56:18.394
cmxg4tj5i002ipl5jn6z6e0go	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.created	User	cmxg4tj4z002epl5js7skq5ok	\N	{"email": "api-test-1796820982179@example.test", "account": "FCP-60863747", "fullName": "API Test Client"}	\N	172.23.0.1	node	{cmxg4tj5e002hpl5ju87j03zu}	2026-12-09 12:56:22.327
cmxg4tk29002vpl5js8yirn2m	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxg4tk1x002spl5jjs56c8yu	\N	{"id": "cmxg4tk1x002spl5jjs56c8yu", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:56:23.493Z", "reference": "DR-20261209-LEEJF90", "updatedAt": "2026-12-09T12:56:23.493Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 12:56:23.506
cmxg4tjbz002npl5jljuiqc36	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4tjbu002mpl5jjrhzl37n	\N	{"id": "cmxg4tjbu002mpl5jjrhzl37n", "seq": "263", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:56:22.554Z", "accountId": "cmxg4tj5e002hpl5ju87j03zu", "createdAt": "2026-12-09T12:56:22.555Z", "direction": "CREDIT", "reference": "TX-20261209-ES8G0H8", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:56:22.456Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-TEST-1"}	\N	172.23.0.1	node	{cmxg4tj5e002hpl5ju87j03zu}	2026-12-09 12:56:22.559
cmxg4tk700030pl5jir1mjjay	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxg4tk1x002spl5jjs56c8yu	{"id": "cmxg4tk1x002spl5jjs56c8yu", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:56:23.493Z", "reference": "DR-20261209-LEEJF90", "updatedAt": "2026-12-09T12:56:23.493Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 12:56:23.676
cmxg4tk8w0035pl5j5td69jkt	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxg4tk1x002spl5jjs56c8yu	{"id": "cmxg4tk1x002spl5jjs56c8yu", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:56:23.493Z", "reference": "DR-20261209-LEEJF90", "updatedAt": "2026-12-09T12:56:23.666Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 12:56:23.744
cmxg4tkdo003apl5jee5frxzc	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 1513a8", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-09 12:56:23.917
cmxg4tkis003bpl5jbb1bk6ak	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 1513a8", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-09 12:56:24.1
cmxg4ufhw000ypl5whzrxp1ni	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxg4ufhj000xpl5w1boyczub	\N	{"id": "cmxg4ufhj000xpl5w1boyczub", "seq": "265", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:04.231Z", "direction": "CREDIT", "reference": "TX-20261209-YDUNMEW", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:57:04.061Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "2f564c74-d736-4d90-bc54-e88b627fdc10", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:57:04.244
cmxg4v4da0021pl5j1ir0m3cp	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4v4d50020pl5jkhcqmaaa	\N	{"id": "cmxg4v4d50020pl5jkhcqmaaa", "seq": "269", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:57:36.472Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:36.473Z", "direction": "CREDIT", "reference": "TX-20261209-Y0JNMUX", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:57:36.401Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:57:36.479
cmxg4v6z0002ipl5jclahgqkl	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.created	User	cmxg4v6yk002epl5jtihlvgxf	\N	{"email": "api-test-1796821059728@example.test", "account": "FCP-19472122", "fullName": "API Test Client"}	\N	172.23.0.1	node	{cmxg4v6yx002hpl5jla1ftbgm}	2026-12-09 12:57:39.852
cmxg4ufp4000zpl5w00ooubh8	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxg4ufhj000xpl5w1boyczub	{"id": "cmxg4ufhj000xpl5w1boyczub", "seq": "265", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:04.231Z", "direction": "CREDIT", "reference": "TX-20261209-YDUNMEW", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:57:04.061Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "2f564c74-d736-4d90-bc54-e88b627fdc10", "rejectionReason": null, "externalReference": null}	{"id": "cmxg4ufhj000xpl5w1boyczub", "seq": "265", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:57:04.494Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:04.231Z", "direction": "CREDIT", "reference": "TX-20261209-YDUNMEW", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:57:04.061Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "2f564c74-d736-4d90-bc54-e88b627fdc10", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:57:04.505
cmxg4ugb30018pl5w75ylfg91	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.created	User	cmxg4ugaf0014pl5wiiqxrxsz	\N	{"email": "api-test-1796821025136@example.test", "account": "FCP-76659735", "fullName": "API Test Client"}	\N	172.23.0.1	node	{cmxg4ugay0017pl5w7wes0o06}	2026-12-09 12:57:05.295
cmxg4ugih001dpl5wc130eyz3	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4ugib001cpl5w88ozfwt1	\N	{"id": "cmxg4ugib001cpl5w88ozfwt1", "seq": "266", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:57:05.554Z", "accountId": "cmxg4ugay0017pl5w7wes0o06", "createdAt": "2026-12-09T12:57:05.555Z", "direction": "CREDIT", "reference": "TX-20261209-KVFXLLU", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:57:05.460Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-TEST-1"}	\N	172.23.0.1	node	{cmxg4ugay0017pl5w7wes0o06}	2026-12-09 12:57:05.562
cmxg4uh8s001lpl5whs243zen	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxg4uh8c001ipl5wp2rczfdz	\N	{"id": "cmxg4uh8c001ipl5wp2rczfdz", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:06.492Z", "reference": "DR-20261209-LEOFX4R", "updatedAt": "2026-12-09T12:57:06.492Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 12:57:06.508
cmxg4uheb001qpl5wj297id1j	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxg4uh8c001ipl5wp2rczfdz	{"id": "cmxg4uh8c001ipl5wp2rczfdz", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:06.492Z", "reference": "DR-20261209-LEOFX4R", "updatedAt": "2026-12-09T12:57:06.492Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 12:57:06.707
cmxg4uhfs001vpl5w96clwril	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxg4uh8c001ipl5wp2rczfdz	{"id": "cmxg4uh8c001ipl5wp2rczfdz", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:06.492Z", "reference": "DR-20261209-LEOFX4R", "updatedAt": "2026-12-09T12:57:06.696Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 12:57:06.76
cmxg4v3it001npl5jq4457l45	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-09 12:57:35.381
cmxg4v427001upl5jvflezomj	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxg4v41z001tpl5jgvu9rjjw	\N	{"id": "cmxg4v41z001tpl5jgvu9rjjw", "seq": "268", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:36.071Z", "direction": "CREDIT", "reference": "TX-20261209-TA0WGRD", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:57:35.968Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "b008a1ff-fddb-4d9e-a268-9138fa3ee435", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:57:36.079
cmxg4v48f001vpl5jyz6vv37d	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxg4v41z001tpl5jgvu9rjjw	{"id": "cmxg4v41z001tpl5jgvu9rjjw", "seq": "268", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:36.071Z", "direction": "CREDIT", "reference": "TX-20261209-TA0WGRD", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:57:35.968Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "b008a1ff-fddb-4d9e-a268-9138fa3ee435", "rejectionReason": null, "externalReference": null}	{"id": "cmxg4v41z001tpl5jgvu9rjjw", "seq": "268", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:57:36.288Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:36.071Z", "direction": "CREDIT", "reference": "TX-20261209-TA0WGRD", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:57:35.968Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "b008a1ff-fddb-4d9e-a268-9138fa3ee435", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:57:36.303
cmxg4xdql002ipl5wyhneonmf	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.created	User	cmxg4xdpz002epl5wory6j0p5	\N	{"email": "api-test-1796821161805@example.test", "account": "FCP-66587769", "fullName": "API Test Client"}	\N	172.23.0.1	node	{cmxg4xdqg002hpl5wbhsis45l}	2026-12-09 12:59:21.933
cmxg4v4hr0029pl5jgzkee9rq	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxg4v4hj0026pl5jb4fwdzp7	{"id": "cmxg4v4d50020pl5jkhcqmaaa", "seq": "269", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:57:36.472Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:36.473Z", "direction": "CREDIT", "reference": "TX-20261209-Y0JNMUX", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:57:36.401Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxg4v4hj0026pl5jb4fwdzp7", "seq": "270", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:57:36.630Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:36.632Z", "direction": "DEBIT", "reference": "RV-20261209-LIT0GSB", "relatedId": "cmxg4v4d50020pl5jkhcqmaaa", "adminNotes": null, "occurredAt": "2026-12-09T12:57:36.630Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261209-Y0JNMUX: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxg4v4d50020pl5jkhcqmaaa,cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:57:36.64
cmxg4v74z002npl5j52m19czu	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4v74w002mpl5j0xvs6mxw	\N	{"id": "cmxg4v74w002mpl5j0xvs6mxw", "seq": "271", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:57:40.063Z", "accountId": "cmxg4v6yx002hpl5jla1ftbgm", "createdAt": "2026-12-09T12:57:40.065Z", "direction": "CREDIT", "reference": "TX-20261209-SF6YRXY", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:57:39.975Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-2e573655"}	\N	172.23.0.1	node	{cmxg4v6yx002hpl5jla1ftbgm}	2026-12-09 12:57:40.068
cmxg4v7ou002vpl5jpiyx9sop	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxg4v7oj002spl5j73978ndd	\N	{"id": "cmxg4v7oj002spl5j73978ndd", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:40.771Z", "reference": "DR-20261209-NXZZYR0", "updatedAt": "2026-12-09T12:57:40.771Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 12:57:40.783
cmxg4v7sm0030pl5jaih3mvwr	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxg4v7oj002spl5j73978ndd	{"id": "cmxg4v7oj002spl5j73978ndd", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:40.771Z", "reference": "DR-20261209-NXZZYR0", "updatedAt": "2026-12-09T12:57:40.771Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 12:57:40.919
cmxg4v7tt0035pl5ja2wlquu1	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxg4v7oj002spl5j73978ndd	{"id": "cmxg4v7oj002spl5j73978ndd", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:40.771Z", "reference": "DR-20261209-NXZZYR0", "updatedAt": "2026-12-09T12:57:40.912Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 12:57:40.961
cmxg4v7vg003apl5jx4ya4tnp	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4v7vb0039pl5j0hpt913s	\N	{"id": "cmxg4v7vb0039pl5j0hpt913s", "seq": "272", "type": "DEPOSIT", "amount": "300", "isDemo": true, "source": "DEPOSIT_REQUEST", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:57:41.014Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:41.015Z", "direction": "CREDIT", "reference": "TX-20261209-R7FBN4Y", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:57:41.005Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Deposit request DR-20261209-NXZZYR0", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "req:cmxg4v7oj002spl5j73978ndd", "rejectionReason": null, "externalReference": "DEMO-BANK-955b8e45"}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:57:41.021
cmxg4v7wk003ipl5jrhlnifku	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.executed	DepositRequest	cmxg4v7oj002spl5j73978ndd	{"id": "cmxg4v7oj002spl5j73978ndd", "amount": "300", "status": "APPROVED", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:57:40.771Z", "reference": "DR-20261209-NXZZYR0", "updatedAt": "2026-12-09T12:57:40.956Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"txStatus": "POSTED", "completedTxId": "cmxg4v7vb0039pl5j0hpt913s"}	\N	172.23.0.1	node	{cmxg4v7vb0039pl5j0hpt913s}	2026-12-09 12:57:41.06
cmxg4v81k003jpl5jk5jsobz4	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft f81666", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-09 12:57:41.241
cmxg4vukm002npl5j9nop5pd7	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4vuki002mpl5jmouhu2e3	\N	{"id": "cmxg4vuki002mpl5jmouhu2e3", "seq": "276", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:58:10.433Z", "accountId": "cmxg4vue0002hpl5j08z4wfs2", "createdAt": "2026-12-09T12:58:10.434Z", "direction": "CREDIT", "reference": "TX-20261209-WNSUIVN", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:10.374Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-24db38b7"}	\N	172.23.0.1	node	{cmxg4vue0002hpl5j08z4wfs2}	2026-12-09 12:58:10.439
cmxg4vv8i0035pl5ju1jrg2u3	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxg4vv3v002spl5j8nmemtf2	{"id": "cmxg4vv3v002spl5j8nmemtf2", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:11.131Z", "reference": "DR-20261209-RL90EEO", "updatedAt": "2026-12-09T12:58:11.237Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 12:58:11.298
cmxg4v87l003kpl5j0x8r5g51	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft f81666", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-09 12:57:41.457
cmxg4vqnd001npl5jd6ozfwwz	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-09 12:58:05.354
cmxg4vr51001upl5j2o9oo8ss	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxg4vr4u001tpl5jnkngcay6	\N	{"id": "cmxg4vr4u001tpl5jnkngcay6", "seq": "273", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:05.982Z", "direction": "CREDIT", "reference": "TX-20261209-VLY0AEX", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:05.906Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "7781b7c5-328a-4354-aa4e-21d2a1560fb1", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:58:05.99
cmxg4vrb3001vpl5jv4ja7lgd	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxg4vr4u001tpl5jnkngcay6	{"id": "cmxg4vr4u001tpl5jnkngcay6", "seq": "273", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:05.982Z", "direction": "CREDIT", "reference": "TX-20261209-VLY0AEX", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:05.906Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "7781b7c5-328a-4354-aa4e-21d2a1560fb1", "rejectionReason": null, "externalReference": null}	{"id": "cmxg4vr4u001tpl5jnkngcay6", "seq": "273", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:58:06.193Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:05.982Z", "direction": "CREDIT", "reference": "TX-20261209-VLY0AEX", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:05.906Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "7781b7c5-328a-4354-aa4e-21d2a1560fb1", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:58:06.207
cmxg4vrtd0021pl5jf51mtm88	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4vrt60020pl5jg3ws3x20	\N	{"id": "cmxg4vrt60020pl5jg3ws3x20", "seq": "274", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:58:06.857Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:06.858Z", "direction": "CREDIT", "reference": "TX-20261209-CBAC0RI", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:06.831Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:58:06.865
cmxg4vry20029pl5js4ynzm9k	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxg4vrxs0026pl5jv0a72hj4	{"id": "cmxg4vrt60020pl5jg3ws3x20", "seq": "274", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:58:06.857Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:06.858Z", "direction": "CREDIT", "reference": "TX-20261209-CBAC0RI", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:06.831Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxg4vrxs0026pl5jv0a72hj4", "seq": "275", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:58:07.023Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:07.025Z", "direction": "DEBIT", "reference": "RV-20261209-W4PFQAP", "relatedId": "cmxg4vrt60020pl5jg3ws3x20", "adminNotes": null, "occurredAt": "2026-12-09T12:58:07.023Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261209-CBAC0RI: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxg4vrt60020pl5jg3ws3x20,cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:58:07.034
cmxg4vue4002ipl5jlqs7g2jt	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.created	User	cmxg4vudl002epl5jsg75sct9	\N	{"email": "api-test-1796821090089@example.test", "account": "FCP-26583992", "fullName": "API Test Client"}	\N	172.23.0.1	node	{cmxg4vue0002hpl5j08z4wfs2}	2026-12-09 12:58:10.204
cmxg4vv43002vpl5jgg3zq4zu	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxg4vv3v002spl5j8nmemtf2	\N	{"id": "cmxg4vv3v002spl5j8nmemtf2", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:11.131Z", "reference": "DR-20261209-RL90EEO", "updatedAt": "2026-12-09T12:58:11.131Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 12:58:11.139
cmxg4vvab003apl5j6lim0c9v	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4vva40039pl5jbprigbve	\N	{"id": "cmxg4vva40039pl5jbprigbve", "seq": "277", "type": "DEPOSIT", "amount": "300", "isDemo": true, "source": "DEPOSIT_REQUEST", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:58:11.354Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:11.356Z", "direction": "CREDIT", "reference": "TX-20261209-ILZJ8JZ", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:11.342Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Deposit request DR-20261209-RL90EEO", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "req:cmxg4vv3v002spl5j8nmemtf2", "rejectionReason": null, "externalReference": "DEMO-BANK-1b29a8e2"}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:58:11.363
cmxg4vvcb003ipl5j3qc4k7un	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.executed	DepositRequest	cmxg4vv3v002spl5j8nmemtf2	{"id": "cmxg4vv3v002spl5j8nmemtf2", "amount": "300", "status": "APPROVED", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:11.131Z", "reference": "DR-20261209-RL90EEO", "updatedAt": "2026-12-09T12:58:11.292Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"txStatus": "POSTED", "completedTxId": "cmxg4vva40039pl5jbprigbve"}	\N	172.23.0.1	node	{cmxg4vva40039pl5jbprigbve}	2026-12-09 12:58:11.435
cmxg4vvl4003jpl5j3n6w07fo	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 7d2c1e", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-09 12:58:11.752
cmxg4vvq1003kpl5jlx1dixuo	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 7d2c1e", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-09 12:58:11.929
cmxg4wfio001npl5joicaorpc	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-09 12:58:37.585
cmxg4wg0u001upl5j4xe4rezy	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxg4wg0n001tpl5jcs1kehcr	\N	{"id": "cmxg4wg0n001tpl5jcs1kehcr", "seq": "278", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:38.231Z", "direction": "CREDIT", "reference": "TX-20261209-NGZVVCT", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:38.157Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "d8992e47-ccc2-40ef-b13b-5d79447cadcd", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:58:38.239
cmxg4wg7f001vpl5jc0ekqseu	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxg4wg0n001tpl5jcs1kehcr	{"id": "cmxg4wg0n001tpl5jcs1kehcr", "seq": "278", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:38.231Z", "direction": "CREDIT", "reference": "TX-20261209-NGZVVCT", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:38.157Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "d8992e47-ccc2-40ef-b13b-5d79447cadcd", "rejectionReason": null, "externalReference": null}	{"id": "cmxg4wg0n001tpl5jcs1kehcr", "seq": "278", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:58:38.459Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:38.231Z", "direction": "CREDIT", "reference": "TX-20261209-NGZVVCT", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:38.157Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "d8992e47-ccc2-40ef-b13b-5d79447cadcd", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:58:38.476
cmxg4wgv40021pl5jzka37g3i	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4wguy0020pl5j5jtu5t9g	\N	{"id": "cmxg4wguy0020pl5j5jtu5t9g", "seq": "279", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:58:39.320Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:39.322Z", "direction": "CREDIT", "reference": "TX-20261209-A0UGB0J", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:39.284Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:58:39.328
cmxg4wnm9002vpl5jmukc1b2v	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxg4wnlo002spl5j8uuevvpb	\N	{"id": "cmxg4wnlo002spl5j8uuevvpb", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:48.061Z", "reference": "DR-20261209-XLRLEEY", "updatedAt": "2026-12-09T12:58:48.061Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 12:58:48.081
cmxg4wh030029pl5jryjch1qg	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxg4wgzs0026pl5jrviojkxf	{"id": "cmxg4wguy0020pl5j5jtu5t9g", "seq": "279", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:58:39.320Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:39.322Z", "direction": "CREDIT", "reference": "TX-20261209-A0UGB0J", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:39.284Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxg4wgzs0026pl5jrviojkxf", "seq": "280", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:58:39.495Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:39.496Z", "direction": "DEBIT", "reference": "RV-20261209-G8HHP0O", "relatedId": "cmxg4wguy0020pl5j5jtu5t9g", "adminNotes": null, "occurredAt": "2026-12-09T12:58:39.495Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261209-A0UGB0J: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxg4wguy0020pl5j5jtu5t9g,cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:58:39.508
cmxg4wlx3002ipl5j4ce2uc8d	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.created	User	cmxg4wlvl002epl5jgi6214ou	\N	{"email": "api-test-1796821125632@example.test", "account": "FCP-52139232", "fullName": "API Test Client"}	\N	172.23.0.1	node	{cmxg4wlwv002hpl5j3v6go59e}	2026-12-09 12:58:45.88
cmxg4wnsg0030pl5jxd22tgj9	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxg4wnlo002spl5j8uuevvpb	{"id": "cmxg4wnlo002spl5j8uuevvpb", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:48.061Z", "reference": "DR-20261209-XLRLEEY", "updatedAt": "2026-12-09T12:58:48.061Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 12:58:48.304
cmxg4wnuh0035pl5jz8kaoaa5	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxg4wnlo002spl5j8uuevvpb	{"id": "cmxg4wnlo002spl5j8uuevvpb", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:48.061Z", "reference": "DR-20261209-XLRLEEY", "updatedAt": "2026-12-09T12:58:48.291Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 12:58:48.377
cmxg4wnxa003apl5jvn42t9la	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4wnx30039pl5jzv014006	\N	{"id": "cmxg4wnx30039pl5jzv014006", "seq": "282", "type": "DEPOSIT", "amount": "300", "isDemo": true, "source": "DEPOSIT_REQUEST", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:58:48.469Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:48.471Z", "direction": "CREDIT", "reference": "TX-20261209-OLLXWXY", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:48.455Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Deposit request DR-20261209-XLRLEEY", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "req:cmxg4wnlo002spl5j8uuevvpb", "rejectionReason": null, "externalReference": "DEMO-BANK-3347f51b"}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:58:48.478
cmxg4wnz3003ipl5j2yvb7k4g	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.executed	DepositRequest	cmxg4wnlo002spl5j8uuevvpb	{"id": "cmxg4wnlo002spl5j8uuevvpb", "amount": "300", "status": "APPROVED", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:58:48.061Z", "reference": "DR-20261209-XLRLEEY", "updatedAt": "2026-12-09T12:58:48.366Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"txStatus": "POSTED", "completedTxId": "cmxg4wnx30039pl5jzv014006"}	\N	172.23.0.1	node	{cmxg4wnx30039pl5jzv014006}	2026-12-09 12:58:48.544
cmxg4wmcz002npl5j5640v4mp	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4wmci002mpl5jgndwd7ff	\N	{"id": "cmxg4wmci002mpl5jgndwd7ff", "seq": "281", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:58:46.432Z", "accountId": "cmxg4wlwv002hpl5j3v6go59e", "createdAt": "2026-12-09T12:58:46.434Z", "direction": "CREDIT", "reference": "TX-20261209-IQ3GSCI", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:58:46.223Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-91d9f3d8"}	\N	172.23.0.1	node	{cmxg4wlwv002hpl5j3v6go59e}	2026-12-09 12:58:46.451
cmxg4wo8o003jpl5j5biviygz	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 0eaac4", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-09 12:58:48.888
cmxg4wopc003kpl5jqtmtd3yz	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 0eaac4", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-09 12:58:49.488
cmxg4xa1k001npl5wuiu81cr1	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-09 12:59:17.145
cmxg4xaj5001upl5wwkve82cf	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxg4xaiz001tpl5wx3wdbi5b	\N	{"id": "cmxg4xaiz001tpl5wx3wdbi5b", "seq": "283", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:17.771Z", "direction": "CREDIT", "reference": "TX-20261209-WYM00LR", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:17.713Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "ce625ee2-f73b-4b36-b73d-458476322188", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:59:17.778
cmxg4xaph001vpl5wpuizkx8i	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxg4xaiz001tpl5wx3wdbi5b	{"id": "cmxg4xaiz001tpl5wx3wdbi5b", "seq": "283", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:17.771Z", "direction": "CREDIT", "reference": "TX-20261209-WYM00LR", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:17.713Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "ce625ee2-f73b-4b36-b73d-458476322188", "rejectionReason": null, "externalReference": null}	{"id": "cmxg4xaiz001tpl5wx3wdbi5b", "seq": "283", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:59:17.994Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:17.771Z", "direction": "CREDIT", "reference": "TX-20261209-WYM00LR", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:17.713Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "ce625ee2-f73b-4b36-b73d-458476322188", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:59:18.005
cmxg4xaui0021pl5wwrp5e86w	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4xaub0020pl5wfzbvesxx	\N	{"id": "cmxg4xaub0020pl5wfzbvesxx", "seq": "284", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:59:18.178Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:18.180Z", "direction": "CREDIT", "reference": "TX-20261209-D6ML5MF", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:18.138Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:59:18.186
cmxg4xayz0029pl5wocak768f	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxg4xayp0026pl5wjjlw142g	{"id": "cmxg4xaub0020pl5wfzbvesxx", "seq": "284", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:59:18.178Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:18.180Z", "direction": "CREDIT", "reference": "TX-20261209-D6ML5MF", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:18.138Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxg4xayp0026pl5wjjlw142g", "seq": "285", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:59:18.336Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:18.338Z", "direction": "DEBIT", "reference": "RV-20261209-6FG0EG5", "relatedId": "cmxg4xaub0020pl5wfzbvesxx", "adminNotes": null, "occurredAt": "2026-12-09T12:59:18.336Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261209-D6ML5MF: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxg4xaub0020pl5wfzbvesxx,cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:59:18.348
cmxg4xdxn002npl5w8fnk2nkf	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4xdxi002mpl5w8aa0pwjv	\N	{"id": "cmxg4xdxi002mpl5w8aa0pwjv", "seq": "286", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:59:22.182Z", "accountId": "cmxg4xdqg002hpl5wbhsis45l", "createdAt": "2026-12-09T12:59:22.183Z", "direction": "CREDIT", "reference": "TX-20261209-EORBKTR", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:22.121Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-2d0453be"}	\N	172.23.0.1	node	{cmxg4xdqg002hpl5wbhsis45l}	2026-12-09 12:59:22.187
cmxg4xek5002vpl5wpy49iofg	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxg4xejm002spl5wq5im6t4o	\N	{"id": "cmxg4xejm002spl5wq5im6t4o", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:22.978Z", "reference": "DR-20261209-HDQ5FKY", "updatedAt": "2026-12-09T12:59:22.978Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 12:59:22.998
cmxg4xeoq0030pl5wv9lhagf8	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxg4xejm002spl5wq5im6t4o	{"id": "cmxg4xejm002spl5wq5im6t4o", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:22.978Z", "reference": "DR-20261209-HDQ5FKY", "updatedAt": "2026-12-09T12:59:22.978Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 12:59:23.162
cmxg4xeqf0035pl5wsuj1zlaf	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxg4xejm002spl5wq5im6t4o	{"id": "cmxg4xejm002spl5wq5im6t4o", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:22.978Z", "reference": "DR-20261209-HDQ5FKY", "updatedAt": "2026-12-09T12:59:23.153Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 12:59:23.224
cmxg4xesx003apl5ws1j9y61m	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4xesk0039pl5wnoft2uqi	\N	{"id": "cmxg4xesk0039pl5wnoft2uqi", "seq": "287", "type": "DEPOSIT", "amount": "300", "isDemo": true, "source": "DEPOSIT_REQUEST", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:59:23.298Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:23.300Z", "direction": "CREDIT", "reference": "TX-20261209-LV0ZSHM", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:23.284Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Deposit request DR-20261209-HDQ5FKY", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "req:cmxg4xejm002spl5wq5im6t4o", "rejectionReason": null, "externalReference": "DEMO-BANK-d69ce6d5"}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:59:23.313
cmxg4xeuf003ipl5wxkwn1135	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.executed	DepositRequest	cmxg4xejm002spl5wq5im6t4o	{"id": "cmxg4xejm002spl5wq5im6t4o", "amount": "300", "status": "APPROVED", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:22.978Z", "reference": "DR-20261209-HDQ5FKY", "updatedAt": "2026-12-09T12:59:23.217Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"txStatus": "POSTED", "completedTxId": "cmxg4xesk0039pl5wnoft2uqi"}	\N	172.23.0.1	node	{cmxg4xesk0039pl5wnoft2uqi}	2026-12-09 12:59:23.367
cmxg4xezu003jpl5wg7e7y45r	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 5acb8f", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-09 12:59:23.562
cmxg4xf4g003kpl5wfe1a4h4v	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 5acb8f", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-09 12:59:23.729
cmxg4xw18001npl5j1ya4b30d	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-09 12:59:45.645
cmxhzm7zp004tqc56q9kzhwrh	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxhzm7zb004oqc56dxwrt497	\N	{"amount": "300", "status": "AWAITING_VERIFICATION", "reference": "DR-20261210-0MI5TTE"}	\N	172.23.0.1	node	{}	2026-12-10 20:06:15.541
cmxg4xwgl001upl5jla2qdlnr	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxg4xwgf001tpl5jaoj7bq69	\N	{"id": "cmxg4xwgf001tpl5jaoj7bq69", "seq": "288", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:46.191Z", "direction": "CREDIT", "reference": "TX-20261209-WAFJ4OP", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:46.135Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "504a7e73-6ca7-4e4e-a70e-f8d6c26891b3", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:59:46.197
cmxg4xx220021pl5j6209f77u	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4xx1z0020pl5jcuia20zz	\N	{"id": "cmxg4xx1z0020pl5jcuia20zz", "seq": "289", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:59:46.966Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:46.967Z", "direction": "CREDIT", "reference": "TX-20261209-JOX9U0D", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:46.928Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:59:46.97
cmxg4y0o60030pl5j3w0tgnea	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxg4y0fc002spl5jjnozx9g5	{"id": "cmxg4y0fc002spl5jjnozx9g5", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:51.336Z", "reference": "DR-20261209-ISUAVIE", "updatedAt": "2026-12-09T12:59:51.336Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 12:59:51.655
cmxg4y0qe0035pl5j5rret15a	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxg4y0fc002spl5jjnozx9g5	{"id": "cmxg4y0fc002spl5jjnozx9g5", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:51.336Z", "reference": "DR-20261209-ISUAVIE", "updatedAt": "2026-12-09T12:59:51.640Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 12:59:51.734
cmxg4y0t7003apl5j0ygq06bc	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4y0t00039pl5j1hy4y03l	\N	{"id": "cmxg4y0t00039pl5j1hy4y03l", "seq": "292", "type": "DEPOSIT", "amount": "300", "isDemo": true, "source": "DEPOSIT_REQUEST", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:59:51.825Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:51.828Z", "direction": "CREDIT", "reference": "TX-20261209-HOQBBHZ", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:51.811Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Deposit request DR-20261209-ISUAVIE", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "req:cmxg4y0fc002spl5jjnozx9g5", "rejectionReason": null, "externalReference": "DEMO-BANK-8a94fe1e"}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:59:51.835
cmxg4y0uq003ipl5jeytso2nu	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.executed	DepositRequest	cmxg4y0fc002spl5jjnozx9g5	{"id": "cmxg4y0fc002spl5jjnozx9g5", "amount": "300", "status": "APPROVED", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:51.336Z", "reference": "DR-20261209-ISUAVIE", "updatedAt": "2026-12-09T12:59:51.727Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"txStatus": "POSTED", "completedTxId": "cmxg4y0t00039pl5j1hy4y03l"}	\N	172.23.0.1	node	{cmxg4y0t00039pl5j1hy4y03l}	2026-12-09 12:59:51.891
cmxg4xwl9001vpl5jgxqw4dl6	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxg4xwgf001tpl5jaoj7bq69	{"id": "cmxg4xwgf001tpl5jaoj7bq69", "seq": "288", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:46.191Z", "direction": "CREDIT", "reference": "TX-20261209-WAFJ4OP", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:46.135Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "504a7e73-6ca7-4e4e-a70e-f8d6c26891b3", "rejectionReason": null, "externalReference": null}	{"id": "cmxg4xwgf001tpl5jaoj7bq69", "seq": "288", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:59:46.356Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:46.191Z", "direction": "CREDIT", "reference": "TX-20261209-WAFJ4OP", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:46.135Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "504a7e73-6ca7-4e4e-a70e-f8d6c26891b3", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:59:46.365
cmxg4xx5u0029pl5jmdlwdvpk	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxg4xx5m0026pl5jsi9dk2lt	{"id": "cmxg4xx1z0020pl5jcuia20zz", "seq": "289", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:59:46.966Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:46.967Z", "direction": "CREDIT", "reference": "TX-20261209-JOX9U0D", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:46.928Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxg4xx5m0026pl5jsi9dk2lt", "seq": "290", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:59:47.097Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:47.098Z", "direction": "DEBIT", "reference": "RV-20261209-4RRMIIN", "relatedId": "cmxg4xx1z0020pl5jcuia20zz", "adminNotes": null, "occurredAt": "2026-12-09T12:59:47.097Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261209-JOX9U0D: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxg4xx1z0020pl5jcuia20zz,cmxg0z7hk000ec49gw00ker8c}	2026-12-09 12:59:47.107
cmxg4xzof002ipl5jj4udrx2t	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.created	User	cmxg4xzni002epl5j3lgsuqpo	\N	{"email": "api-test-1796821190188@example.test", "account": "FCP-58545230", "fullName": "API Test Client"}	\N	172.23.0.1	node	{cmxg4xzo8002hpl5jzsxps9ty}	2026-12-09 12:59:50.367
cmxg4xzv3002npl5jkmhrbbrj	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg4xzuz002mpl5jgnb3mxml	\N	{"id": "cmxg4xzuz002mpl5jgnb3mxml", "seq": "291", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T12:59:50.602Z", "accountId": "cmxg4xzo8002hpl5jzsxps9ty", "createdAt": "2026-12-09T12:59:50.603Z", "direction": "CREDIT", "reference": "TX-20261209-KSPCPSH", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T12:59:50.544Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-37e6e4e5"}	\N	172.23.0.1	node	{cmxg4xzo8002hpl5jzsxps9ty}	2026-12-09 12:59:50.608
cmxg4y0fs002vpl5jj667vr7t	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxg4y0fc002spl5jjnozx9g5	\N	{"id": "cmxg4y0fc002spl5jjnozx9g5", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T12:59:51.336Z", "reference": "DR-20261209-ISUAVIE", "updatedAt": "2026-12-09T12:59:51.336Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 12:59:51.352
cmxg4y11f003jpl5jur0wr33r	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft e28341", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-09 12:59:52.131
cmxg5d6j8002npn66p6g8n4wy	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg5d6j4002mpn664bd6orj5	\N	{"id": "cmxg5d6j4002mpn664bd6orj5", "seq": "296", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:11:39.087Z", "accountId": "cmxg5d6cl002hpn66j201nxs0", "createdAt": "2026-12-09T13:11:39.089Z", "direction": "CREDIT", "reference": "TX-20261209-DLT0W0O", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:11:39.031Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-cec159cf"}	\N	172.23.0.1	node	{cmxg5d6cl002hpn66j201nxs0}	2026-12-09 13:11:39.092
cmxg4y15w003kpl5j1qpc7cnl	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft e28341", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-09 12:59:52.293
cmxg5d3ku001npn66eb8pdbz3	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-09 13:11:35.262
cmxg5d3xy001upn66znk2yark	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxg5d3xq001tpn6664539goq	\N	{"id": "cmxg5d3xq001tpn6664539goq", "seq": "293", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:11:35.726Z", "direction": "CREDIT", "reference": "TX-20261209-R0WCHRT", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:11:35.681Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "9f3812d1-4e9f-4e60-a269-b462a760a844", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:11:35.735
cmxg5d42a001vpn66mfa2ctzb	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxg5d3xq001tpn6664539goq	{"id": "cmxg5d3xq001tpn6664539goq", "seq": "293", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:11:35.726Z", "direction": "CREDIT", "reference": "TX-20261209-R0WCHRT", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:11:35.681Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "9f3812d1-4e9f-4e60-a269-b462a760a844", "rejectionReason": null, "externalReference": null}	{"id": "cmxg5d3xq001tpn6664539goq", "seq": "293", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:11:35.865Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:11:35.726Z", "direction": "CREDIT", "reference": "TX-20261209-R0WCHRT", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:11:35.681Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "9f3812d1-4e9f-4e60-a269-b462a760a844", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:11:35.89
cmxg5d4ee0021pn66mec06h3q	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg5d4e80020pn66fufa6ynk	\N	{"id": "cmxg5d4e80020pn66fufa6ynk", "seq": "294", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:11:36.320Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:11:36.321Z", "direction": "CREDIT", "reference": "TX-20261209-QURBNP2", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:11:36.299Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:11:36.327
cmxg5d4hq0029pn660450jyxf	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxg5d4hh0026pn66w8htd207	{"id": "cmxg5d4e80020pn66fufa6ynk", "seq": "294", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:11:36.320Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:11:36.321Z", "direction": "CREDIT", "reference": "TX-20261209-QURBNP2", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:11:36.299Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxg5d4hh0026pn66w8htd207", "seq": "295", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:11:36.436Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:11:36.437Z", "direction": "DEBIT", "reference": "RV-20261209-D0XYBKF", "relatedId": "cmxg5d4e80020pn66fufa6ynk", "adminNotes": null, "occurredAt": "2026-12-09T13:11:36.436Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261209-QURBNP2: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxg5d4e80020pn66fufa6ynk,cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:11:36.446
cmxg5d6cn002ipn66yy2axm64	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.created	User	cmxg5d6ca002epn66wojh5jmv	\N	{"email": "api-test-real@example.test", "account": "FCP-87365352", "fullName": "API Test Client"}	\N	172.23.0.1	node	{cmxg5d6cl002hpn66j201nxs0}	2026-12-09 13:11:38.856
cmxg5d6y1002vpn66ddefnokf	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxg5d6xt002spn664s8k5pmx	\N	{"id": "cmxg5d6xt002spn664s8k5pmx", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:11:39.617Z", "reference": "DR-20261209-RC6T8LB", "updatedAt": "2026-12-09T13:11:39.617Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 13:11:39.625
cmxg5d70v0030pn66fcmigxu9	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxg5d6xt002spn664s8k5pmx	{"id": "cmxg5d6xt002spn664s8k5pmx", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:11:39.617Z", "reference": "DR-20261209-RC6T8LB", "updatedAt": "2026-12-09T13:11:39.617Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 13:11:39.727
cmxg5d7210035pn66dd0lujeg	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxg5d6xt002spn664s8k5pmx	{"id": "cmxg5d6xt002spn664s8k5pmx", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:11:39.617Z", "reference": "DR-20261209-RC6T8LB", "updatedAt": "2026-12-09T13:11:39.722Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 13:11:39.769
cmxg5d736003apn66lyqo5b7q	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg5d7320039pn66onnwdpay	\N	{"id": "cmxg5d7320039pn66onnwdpay", "seq": "297", "type": "DEPOSIT", "amount": "300", "isDemo": true, "source": "DEPOSIT_REQUEST", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:11:39.805Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:11:39.807Z", "direction": "CREDIT", "reference": "TX-20261209-RRUHX0U", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:11:39.799Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Deposit request DR-20261209-RC6T8LB", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "req:cmxg5d6xt002spn664s8k5pmx", "rejectionReason": null, "externalReference": "DEMO-BANK-272283b7"}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:11:39.81
cmxg5d73w003ipn66mymfovdt	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.executed	DepositRequest	cmxg5d6xt002spn664s8k5pmx	{"id": "cmxg5d6xt002spn664s8k5pmx", "amount": "300", "status": "APPROVED", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:11:39.617Z", "reference": "DR-20261209-RC6T8LB", "updatedAt": "2026-12-09T13:11:39.765Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"txStatus": "POSTED", "completedTxId": "cmxg5d7320039pn66onnwdpay"}	\N	172.23.0.1	node	{cmxg5d7320039pn66onnwdpay}	2026-12-09 13:11:39.837
cmxg5d78d003jpn66bm2wf7km	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft c2c1ad", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-09 13:11:39.997
cmxg5d7ca003kpn66spo79f6l	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft c2c1ad", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-09 13:11:40.138
cmxg5jf9q001npn56syv0df66	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-09 13:16:30.35
cmxg5jfll001upn562o9j3m6x	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxg5jflh001tpn56ku4cy1tb	\N	{"id": "cmxg5jflh001tpn56ku4cy1tb", "seq": "298", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:30.773Z", "direction": "CREDIT", "reference": "TX-20261209-RAPBLM0", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:30.744Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "4e898171-2783-4d50-808c-9fb12c0668c3", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:16:30.778
cmxg5jfp4001vpn56vy8izxvg	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxg5jflh001tpn56ku4cy1tb	{"id": "cmxg5jflh001tpn56ku4cy1tb", "seq": "298", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:30.773Z", "direction": "CREDIT", "reference": "TX-20261209-RAPBLM0", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:30.744Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "4e898171-2783-4d50-808c-9fb12c0668c3", "rejectionReason": null, "externalReference": null}	{"id": "cmxg5jflh001tpn56ku4cy1tb", "seq": "298", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:16:30.897Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:30.773Z", "direction": "CREDIT", "reference": "TX-20261209-RAPBLM0", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:30.744Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "4e898171-2783-4d50-808c-9fb12c0668c3", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:16:30.905
cmxg5jfzq0021pn56nlx6iiic	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg5jfzn0020pn56k3n9bp0g	\N	{"id": "cmxg5jfzn0020pn56k3n9bp0g", "seq": "299", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:16:31.283Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:31.283Z", "direction": "CREDIT", "reference": "TX-20261209-30JMHGI", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:31.257Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:16:31.287
cmxg5jg2v0029pn568zqra6gu	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxg5jg2q0026pn562upqkd0w	{"id": "cmxg5jfzn0020pn56k3n9bp0g", "seq": "299", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:16:31.283Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:31.283Z", "direction": "CREDIT", "reference": "TX-20261209-30JMHGI", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:31.257Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxg5jg2q0026pn562upqkd0w", "seq": "300", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:16:31.394Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:31.394Z", "direction": "DEBIT", "reference": "RV-20261209-ESWYCFQ", "relatedId": "cmxg5jfzn0020pn56k3n9bp0g", "adminNotes": null, "occurredAt": "2026-12-09T13:16:31.394Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261209-30JMHGI: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxg5jfzn0020pn56k3n9bp0g,cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:16:31.4
cmxg5jhna002fpn568in9nxe6	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg5jhn8002epn56qfp7lk0c	\N	{"id": "cmxg5jhn8002epn56qfp7lk0c", "seq": "301", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:16:33.427Z", "accountId": "cmxg5d6cl002hpn66j201nxs0", "createdAt": "2026-12-09T13:16:33.428Z", "direction": "CREDIT", "reference": "TX-20261209-U2EPPXW", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:33.384Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-a871b38c"}	\N	172.23.0.1	node	{cmxg5d6cl002hpn66j201nxs0}	2026-12-09 13:16:33.431
cmxg5jhyp002npn562m9yzyxc	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxg5jhyj002kpn56gbd3ta76	\N	{"id": "cmxg5jhyj002kpn56gbd3ta76", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:33.835Z", "reference": "DR-20261209-0JSGVD8", "updatedAt": "2026-12-09T13:16:33.835Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 13:16:33.841
cmxg5ji1j002spn56t52cv397	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxg5jhyj002kpn56gbd3ta76	{"id": "cmxg5jhyj002kpn56gbd3ta76", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:33.835Z", "reference": "DR-20261209-0JSGVD8", "updatedAt": "2026-12-09T13:16:33.835Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 13:16:33.944
cmxg5ji2c002xpn56u133smya	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxg5jhyj002kpn56gbd3ta76	{"id": "cmxg5jhyj002kpn56gbd3ta76", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:33.835Z", "reference": "DR-20261209-0JSGVD8", "updatedAt": "2026-12-09T13:16:33.939Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 13:16:33.972
cmxg5ji3j0032pn569ztr1gaf	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg5ji3f0031pn5627btv4rt	\N	{"id": "cmxg5ji3f0031pn5627btv4rt", "seq": "302", "type": "DEPOSIT", "amount": "300", "isDemo": true, "source": "DEPOSIT_REQUEST", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:16:34.011Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:34.012Z", "direction": "CREDIT", "reference": "TX-20261209-CPAN23E", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:34.003Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Deposit request DR-20261209-0JSGVD8", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "req:cmxg5jhyj002kpn56gbd3ta76", "rejectionReason": null, "externalReference": "DEMO-BANK-aff82f5e"}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:16:34.015
cmxg5ji49003apn569r42ov62	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.executed	DepositRequest	cmxg5jhyj002kpn56gbd3ta76	{"id": "cmxg5jhyj002kpn56gbd3ta76", "amount": "300", "status": "APPROVED", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:33.835Z", "reference": "DR-20261209-0JSGVD8", "updatedAt": "2026-12-09T13:16:33.970Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"txStatus": "POSTED", "completedTxId": "cmxg5ji3f0031pn5627btv4rt"}	\N	172.23.0.1	node	{cmxg5ji3f0031pn5627btv4rt}	2026-12-09 13:16:34.041
cmxg5ji82003bpn56jhrq6pqp	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 81cf28", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-09 13:16:34.178
cmxg5jian003cpn56o1vftaro	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 81cf28", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-09 13:16:34.272
cmxg5jq7l001npn56ylrx9g2n	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-09 13:16:44.53
cmxg5jqiw001upn56f6q3xa7a	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxg5jqit001tpn56sdkml0zt	\N	{"id": "cmxg5jqit001tpn56sdkml0zt", "seq": "303", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:44.933Z", "direction": "CREDIT", "reference": "TX-20261209-F9FBREI", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:44.891Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "d0a23aae-85a1-4670-90b2-d0e811681d30", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:16:44.936
cmxg5jqm7001vpn56kadacrmi	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxg5jqit001tpn56sdkml0zt	{"id": "cmxg5jqit001tpn56sdkml0zt", "seq": "303", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:44.933Z", "direction": "CREDIT", "reference": "TX-20261209-F9FBREI", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:44.891Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "d0a23aae-85a1-4670-90b2-d0e811681d30", "rejectionReason": null, "externalReference": null}	{"id": "cmxg5jqit001tpn56sdkml0zt", "seq": "303", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:16:45.049Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:44.933Z", "direction": "CREDIT", "reference": "TX-20261209-F9FBREI", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:44.891Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "d0a23aae-85a1-4670-90b2-d0e811681d30", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:16:45.056
cmxg5jqwn0021pn5677bq3gcf	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg5jqwj0020pn56kmcc5728	\N	{"id": "cmxg5jqwj0020pn56kmcc5728", "seq": "304", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:16:45.426Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:45.427Z", "direction": "CREDIT", "reference": "TX-20261209-ZFLZBH7", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:45.404Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:16:45.431
cmxg5jsk6002fpn56gxx6xlv4	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg5jsk3002epn56f6j6envs	\N	{"id": "cmxg5jsk3002epn56f6j6envs", "seq": "306", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:16:47.571Z", "accountId": "cmxg5d6cl002hpn66j201nxs0", "createdAt": "2026-12-09T13:16:47.572Z", "direction": "CREDIT", "reference": "TX-20261209-D4GFF1H", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:47.502Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-31173532"}	\N	172.23.0.1	node	{cmxg5d6cl002hpn66j201nxs0}	2026-12-09 13:16:47.575
cmxg5jqzg0029pn56ij27a4vy	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxg5jqzb0026pn56cwwzzb1u	{"id": "cmxg5jqwj0020pn56kmcc5728", "seq": "304", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:16:45.426Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:45.427Z", "direction": "CREDIT", "reference": "TX-20261209-ZFLZBH7", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:45.404Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxg5jqzb0026pn56cwwzzb1u", "seq": "305", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:16:45.526Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:45.527Z", "direction": "DEBIT", "reference": "RV-20261209-TSNSNWZ", "relatedId": "cmxg5jqwj0020pn56kmcc5728", "adminNotes": null, "occurredAt": "2026-12-09T13:16:45.526Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261209-ZFLZBH7: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxg5jqwj0020pn56kmcc5728,cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:16:45.533
cmxg5jsy7002spn56wzagdlm3	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxg5jsv2002kpn56xahszo7b	{"id": "cmxg5jsv2002kpn56xahszo7b", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:47.966Z", "reference": "DR-20261209-JVIWX7Y", "updatedAt": "2026-12-09T13:16:47.966Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 13:16:48.08
cmxg5jsz1002xpn561oyr88gc	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxg5jsv2002kpn56xahszo7b	{"id": "cmxg5jsv2002kpn56xahszo7b", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:47.966Z", "reference": "DR-20261209-JVIWX7Y", "updatedAt": "2026-12-09T13:16:48.075Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 13:16:48.109
cmxg5jt040032pn566pqvy8xl	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxg5jt010031pn563ona3fkq	\N	{"id": "cmxg5jt010031pn563ona3fkq", "seq": "307", "type": "DEPOSIT", "amount": "300", "isDemo": true, "source": "DEPOSIT_REQUEST", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T13:16:48.145Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:48.146Z", "direction": "CREDIT", "reference": "TX-20261209-9UAVBOO", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T13:16:48.139Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Deposit request DR-20261209-JVIWX7Y", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "req:cmxg5jsv2002kpn56xahszo7b", "rejectionReason": null, "externalReference": "DEMO-BANK-bf085162"}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 13:16:48.148
cmxg5jt0q003apn56lxovjt3z	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.executed	DepositRequest	cmxg5jsv2002kpn56xahszo7b	{"id": "cmxg5jsv2002kpn56xahszo7b", "amount": "300", "status": "APPROVED", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:47.966Z", "reference": "DR-20261209-JVIWX7Y", "updatedAt": "2026-12-09T13:16:48.106Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"txStatus": "POSTED", "completedTxId": "cmxg5jt010031pn563ona3fkq"}	\N	172.23.0.1	node	{cmxg5jt010031pn563ona3fkq}	2026-12-09 13:16:48.17
cmxg5jsv7002npn56776280xc	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxg5jsv2002kpn56xahszo7b	\N	{"id": "cmxg5jsv2002kpn56xahszo7b", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T13:16:47.966Z", "reference": "DR-20261209-JVIWX7Y", "updatedAt": "2026-12-09T13:16:47.966Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 13:16:47.971
cmxg5jt4r003bpn5607hpksb2	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft c44407", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-09 13:16:48.315
cmxg5jt75003cpn56op62s098	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft c44407", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-09 13:16:48.401
cmxgm72i9001no06w1eszoy7u	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-09 21:02:47.41
cmxgm733e001uo06wxg374kag	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxgm732r001to06wddznu6lo	\N	{"id": "cmxgm732r001to06wddznu6lo", "seq": "308", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:02:48.147Z", "direction": "CREDIT", "reference": "TX-20261209-BWCE07K", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:02:48.091Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "3ad17843-b4fa-4513-95d6-eaccfec054e1", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 21:02:48.171
cmxgm739m001vo06wvogbtmc6	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxgm732r001to06wddznu6lo	{"id": "cmxgm732r001to06wddznu6lo", "seq": "308", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:02:48.147Z", "direction": "CREDIT", "reference": "TX-20261209-BWCE07K", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:02:48.091Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "3ad17843-b4fa-4513-95d6-eaccfec054e1", "rejectionReason": null, "externalReference": null}	{"id": "cmxgm732r001to06wddznu6lo", "seq": "308", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T21:02:48.342Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:02:48.147Z", "direction": "CREDIT", "reference": "TX-20261209-BWCE07K", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:02:48.091Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "3ad17843-b4fa-4513-95d6-eaccfec054e1", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 21:02:48.394
cmxgm73sf0021o06w8omldci4	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxgm73sa0020o06wfsneel2x	\N	{"id": "cmxgm73sa0020o06wfsneel2x", "seq": "309", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T21:02:49.065Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:02:49.066Z", "direction": "CREDIT", "reference": "TX-20261209-R7RTRQ8", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:02:49.041Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 21:02:49.071
cmxgm76p4002fo06ws6lfihb5	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxgm76or002eo06w5js79gd8	\N	{"id": "cmxgm76or002eo06w5js79gd8", "seq": "311", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T21:02:52.826Z", "accountId": "cmxg5d6cl002hpn66j201nxs0", "createdAt": "2026-12-09T21:02:52.827Z", "direction": "CREDIT", "reference": "TX-20261209-ISPH3H0", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:02:52.752Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-cd91bf20"}	\N	172.23.0.1	node	{cmxg5d6cl002hpn66j201nxs0}	2026-12-09 21:02:52.841
cmxgm73yu0029o06wusi9rqsf	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxgm73yk0026o06wlabg814d	{"id": "cmxgm73sa0020o06wfsneel2x", "seq": "309", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T21:02:49.065Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:02:49.066Z", "direction": "CREDIT", "reference": "TX-20261209-R7RTRQ8", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:02:49.041Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxgm73yk0026o06wlabg814d", "seq": "310", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T21:02:49.291Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:02:49.292Z", "direction": "DEBIT", "reference": "RV-20261209-5EMQ6UK", "relatedId": "cmxgm73sa0020o06wfsneel2x", "adminNotes": null, "occurredAt": "2026-12-09T21:02:49.291Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261209-R7RTRQ8: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxgm73sa0020o06wfsneel2x,cmxg0z7hk000ec49gw00ker8c}	2026-12-09 21:02:49.302
cmxgm779v002no06w43eclrh3	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxgm779b002ko06w7xjivupm	\N	{"id": "cmxgm779b002ko06w7xjivupm", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:02:53.567Z", "reference": "DR-20261209-MPVBLLO", "updatedAt": "2026-12-09T21:02:53.567Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 21:02:53.587
cmxgm77ey002so06ws53wh8o1	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxgm779b002ko06w7xjivupm	{"id": "cmxgm779b002ko06w7xjivupm", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:02:53.567Z", "reference": "DR-20261209-MPVBLLO", "updatedAt": "2026-12-09T21:02:53.567Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 21:02:53.77
cmxgm77gr002xo06wh8tozeqo	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxgm779b002ko06w7xjivupm	{"id": "cmxgm779b002ko06w7xjivupm", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:02:53.567Z", "reference": "DR-20261209-MPVBLLO", "updatedAt": "2026-12-09T21:02:53.763Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 21:02:53.836
cmxgm77iu0032o06wz6mikht0	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxgm77io0031o06wylrudlek	\N	{"id": "cmxgm77io0031o06wylrudlek", "seq": "312", "type": "DEPOSIT", "amount": "300", "isDemo": true, "source": "DEPOSIT_REQUEST", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T21:02:53.903Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:02:53.905Z", "direction": "CREDIT", "reference": "TX-20261209-NGKXULN", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:02:53.891Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Deposit request DR-20261209-MPVBLLO", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "req:cmxgm779b002ko06w7xjivupm", "rejectionReason": null, "externalReference": "DEMO-BANK-5de4a773"}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 21:02:53.911
cmxgm77k3003ao06wixsobh8o	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.executed	DepositRequest	cmxgm779b002ko06w7xjivupm	{"id": "cmxgm779b002ko06w7xjivupm", "amount": "300", "status": "APPROVED", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:02:53.567Z", "reference": "DR-20261209-MPVBLLO", "updatedAt": "2026-12-09T21:02:53.828Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"txStatus": "POSTED", "completedTxId": "cmxgm77io0031o06wylrudlek"}	\N	172.23.0.1	node	{cmxgm77io0031o06wylrudlek}	2026-12-09 21:02:53.956
cmxgm77t7003bo06wdmh0mqh4	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 498ce5", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-09 21:02:54.284
cmxgm77zm003co06wvz7sy5fd	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 498ce5", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-09 21:02:54.514
cmxgm9j7o001no0694mmzq5sp	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-09 21:04:42.372
cmxgm9jsw001uo069mdhf7ned	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxgm9jso001to069u3qlrixg	\N	{"id": "cmxgm9jso001to069u3qlrixg", "seq": "313", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:04:43.128Z", "direction": "CREDIT", "reference": "TX-20261209-V0HLTDF", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:04:43.063Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "3c9f48f6-a70b-4a81-b016-b60c9644790f", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 21:04:43.137
cmxgm9jxa001vo0692792w8ul	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxgm9jso001to069u3qlrixg	{"id": "cmxgm9jso001to069u3qlrixg", "seq": "313", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:04:43.128Z", "direction": "CREDIT", "reference": "TX-20261209-V0HLTDF", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:04:43.063Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "3c9f48f6-a70b-4a81-b016-b60c9644790f", "rejectionReason": null, "externalReference": null}	{"id": "cmxgm9jso001to069u3qlrixg", "seq": "313", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T21:04:43.284Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:04:43.128Z", "direction": "CREDIT", "reference": "TX-20261209-V0HLTDF", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:04:43.063Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "3c9f48f6-a70b-4a81-b016-b60c9644790f", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 21:04:43.294
cmxgm9kav0021o069ngzrtaxv	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxgm9ka90020o069407z0spj	\N	{"id": "cmxgm9ka90020o069407z0spj", "seq": "314", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T21:04:43.760Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:04:43.761Z", "direction": "CREDIT", "reference": "TX-20261209-KW7EIXN", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:04:43.724Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 21:04:43.783
cmxgm9qmx002fo069607qao9x	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxgm9qlm002eo069p9gatj5w	\N	{"id": "cmxgm9qlm002eo069p9gatj5w", "seq": "316", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T21:04:51.939Z", "accountId": "cmxg5d6cl002hpn66j201nxs0", "createdAt": "2026-12-09T21:04:51.945Z", "direction": "CREDIT", "reference": "TX-20261209-GUTTOMG", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:04:51.726Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-2e17ba0e"}	\N	172.23.0.1	node	{cmxg5d6cl002hpn66j201nxs0}	2026-12-09 21:04:51.993
cmxgm9l8e0029o069hi4iwlqg	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxgm9l6c0026o069onwg28b0	{"id": "cmxgm9ka90020o069407z0spj", "seq": "314", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T21:04:43.760Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:04:43.761Z", "direction": "CREDIT", "reference": "TX-20261209-KW7EIXN", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:04:43.724Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxgm9l6c0026o069onwg28b0", "seq": "315", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T21:04:44.908Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:04:44.915Z", "direction": "DEBIT", "reference": "RV-20261209-M419ZQE", "relatedId": "cmxgm9ka90020o069407z0spj", "adminNotes": null, "occurredAt": "2026-12-09T21:04:44.908Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261209-KW7EIXN: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxgm9ka90020o069407z0spj,cmxg0z7hk000ec49gw00ker8c}	2026-12-09 21:04:44.99
cmxgm9v3p002no069h7s55z5z	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxgm9v3a002ko069280ebb56	\N	{"id": "cmxgm9v3a002ko069280ebb56", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:04:57.766Z", "reference": "DR-20261209-LICAYSI", "updatedAt": "2026-12-09T21:04:57.766Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	\N	172.23.0.1	node	{}	2026-12-09 21:04:57.782
cmxgm9v9m002so0691j3hsx48	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxgm9v3a002ko069280ebb56	{"id": "cmxgm9v3a002ko069280ebb56", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:04:57.766Z", "reference": "DR-20261209-LICAYSI", "updatedAt": "2026-12-09T21:04:57.766Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-09 21:04:57.994
cmxgm9vbj002xo069imzv2ueq	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxgm9v3a002ko069280ebb56	{"id": "cmxgm9v3a002ko069280ebb56", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:04:57.766Z", "reference": "DR-20261209-LICAYSI", "updatedAt": "2026-12-09T21:04:57.986Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-09 21:04:58.064
cmxgm9vdk0032o069ivxa6xfv	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxgm9vde0031o069w3lj68m5	\N	{"id": "cmxgm9vde0031o069w3lj68m5", "seq": "317", "type": "DEPOSIT", "amount": "300", "isDemo": true, "source": "DEPOSIT_REQUEST", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-09T21:04:58.128Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:04:58.130Z", "direction": "CREDIT", "reference": "TX-20261209-549W0DA", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-09T21:04:58.116Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Deposit request DR-20261209-LICAYSI", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "req:cmxgm9v3a002ko069280ebb56", "rejectionReason": null, "externalReference": "DEMO-BANK-a86e8aa0"}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-09 21:04:58.137
cmxgm9vf2003ao069l1ez6zqr	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.executed	DepositRequest	cmxgm9v3a002ko069280ebb56	{"id": "cmxgm9v3a002ko069280ebb56", "amount": "300", "status": "APPROVED", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-09T21:04:57.766Z", "reference": "DR-20261209-LICAYSI", "updatedAt": "2026-12-09T21:04:58.056Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"txStatus": "POSTED", "completedTxId": "cmxgm9vde0031o069w3lj68m5"}	\N	172.23.0.1	node	{cmxgm9vde0031o069w3lj68m5}	2026-12-09 21:04:58.191
cmxgm9vl6003bo069aum0bqx0	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 90bf9a", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-09 21:04:58.41
cmxgm9vw7003co06941foivqm	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft 90bf9a", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-09 21:04:58.807
cmxhyqrh2001nqc6lyqco1qvn	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-10 19:41:47.799
cmxhzk0ht0023qc5jeitdizcu	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.cancelled	DepositRequest	cmxhzk0db001vqc5jhqok407s	\N	{"status": "CANCELLED"}	\N	172.23.0.1	node	{}	2026-12-10 20:04:32.513
cmxhzm84n004wqc5620w0puhk	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.verified	DepositRequest	cmxhzm7zb004oqc56dxwrt497	\N	{"status": "PENDING"}	\N	172.23.0.1	node	{}	2026-12-10 20:06:15.719
cmxhyqrt8001uqc6l10ojw9uj	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxhyqrsw001tqc6l0hesmd8h	\N	{"id": "cmxhyqrsw001tqc6l0hesmd8h", "seq": "318", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T19:41:48.224Z", "direction": "CREDIT", "reference": "TX-20261210-X8AGPAM", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T19:41:48.189Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "a98fb04e-952a-44bd-b813-8f888651eaf7", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-10 19:41:48.236
cmxhyqrxi001vqc6l04dm5npi	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxhyqrsw001tqc6l0hesmd8h	{"id": "cmxhyqrsw001tqc6l0hesmd8h", "seq": "318", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T19:41:48.224Z", "direction": "CREDIT", "reference": "TX-20261210-X8AGPAM", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T19:41:48.189Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "a98fb04e-952a-44bd-b813-8f888651eaf7", "rejectionReason": null, "externalReference": null}	{"id": "cmxhyqrsw001tqc6l0hesmd8h", "seq": "318", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T19:41:48.363Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T19:41:48.224Z", "direction": "CREDIT", "reference": "TX-20261210-X8AGPAM", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T19:41:48.189Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "a98fb04e-952a-44bd-b813-8f888651eaf7", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-10 19:41:48.39
cmxhyqs9d0021qc6l0h9x8h6f	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxhyqs980020qc6lpf5a4m1s	\N	{"id": "cmxhyqs980020qc6lpf5a4m1s", "seq": "319", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T19:41:48.811Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T19:41:48.813Z", "direction": "CREDIT", "reference": "TX-20261210-FTKR6WD", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T19:41:48.770Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-10 19:41:48.818
cmxhyqse10029qc6l0kgohts3	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxhyqsdt0026qc6l7u9etcj1	{"id": "cmxhyqs980020qc6lpf5a4m1s", "seq": "319", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T19:41:48.811Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T19:41:48.813Z", "direction": "CREDIT", "reference": "TX-20261210-FTKR6WD", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T19:41:48.770Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxhyqsdt0026qc6l7u9etcj1", "seq": "320", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T19:41:48.976Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T19:41:48.977Z", "direction": "DEBIT", "reference": "RV-20261210-7I6IVDG", "relatedId": "cmxhyqs980020qc6lpf5a4m1s", "adminNotes": null, "occurredAt": "2026-12-10T19:41:48.976Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261210-FTKR6WD: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxhyqs980020qc6lpf5a4m1s,cmxg0z7hk000ec49gw00ker8c}	2026-12-10 19:41:48.985
cmxhywvrl002fqc6l22104v52	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxhywvr4002eqc6lgno9glv0	\N	{"id": "cmxhywvr4002eqc6lgno9glv0", "seq": "321", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T19:46:33.278Z", "accountId": "cmxg5d6cl002hpn66j201nxs0", "createdAt": "2026-12-10T19:46:33.280Z", "direction": "CREDIT", "reference": "TX-20261210-VJJRT0U", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T19:46:30.945Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-959c2dfe"}	\N	172.23.0.1	node	{cmxg5d6cl002hpn66j201nxs0}	2026-12-10 19:46:33.297
cmxhyxldf002pqc6lp83n5jji	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxhyxla4002kqc6lyvyry2w5	\N	{"amount": "300", "status": "AWAITING_VERIFICATION", "reference": "DR-20261210-ZGLAMCI"}	\N	172.23.0.1	node	{}	2026-12-10 19:47:06.483
cmxhzk2md003yqc5js6sfxfyc	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxhzk2m4003xqc5j1l9spqq1	\N	{"id": "cmxhzk2m4003xqc5j1l9spqq1", "seq": "322", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:04:35.261Z", "direction": "CREDIT", "reference": "TX-20261210-RNY2UCO", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T20:04:35.213Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "c447b6da-1418-4a7b-a0ea-379829ece19c", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-10 20:04:35.27
cmxhyxmw5002qqc6l7g8ka0o2	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft ed83a3", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-10 19:47:08.441
cmxhyxt5g002rqc6l9jbzk81j	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft ed83a3", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-10 19:47:16.564
cmxhzibel0032qc6ls9j9wmqq	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxhzibdi002xqc6lejf9c05m	\N	{"amount": "500", "status": "AWAITING_VERIFICATION", "reference": "DR-20261210-1WOOCRZ"}	\N	172.23.0.1	node	{}	2026-12-10 20:03:13.342
cmxhzibxo003bqc6lsi4a5o4e	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.verified	DepositRequest	cmxhzibdi002xqc6lejf9c05m	\N	{"status": "PENDING"}	\N	172.23.0.1	node	{}	2026-12-10 20:03:14.028
cmxhzicg0003oqc6ll395e4sr	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxhzicfl003jqc6l4tvsl85p	\N	{"amount": "123", "status": "AWAITING_VERIFICATION", "reference": "DR-20261210-GUU4MHE"}	\N	172.23.0.1	node	{}	2026-12-10 20:03:14.689
cmxhziclc003rqc6llhdt41zt	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.verified	DepositRequest	cmxhzicfl003jqc6l4tvsl85p	\N	{"status": "PENDING"}	\N	172.23.0.1	node	{}	2026-12-10 20:03:14.88
cmxhzie8w0048qc6leswwahyf	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	account.restricted	ClientAccount	cmxg0z9q400bac49g7i1g0rbu	{"status": "ACTIVE"}	{"until": null, "status": "RESTRICTED", "reviewAt": null}	Test security hold	172.23.0.1	node	{cmxg0z9pr00b7c49gdtwhnhli}	2026-12-10 20:03:17.025
cmxhziel1004fqc6lsdu64vsz	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	account.restriction_lifted	ClientAccount	cmxg0z9q400bac49g7i1g0rbu	{"reason": "Test security hold", "status": "RESTRICTED"}	{"status": "ACTIVE"}	\N	172.23.0.1	node	{cmxg0z9pr00b7c49gdtwhnhli}	2026-12-10 20:03:17.461
cmxhzif1m004sqc6lwjo44r37	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxhzif1d004nqc6lbow9exfw	\N	{"amount": "200", "status": "AWAITING_VERIFICATION", "reference": "DR-20261210-KZXXO0K"}	\N	172.23.0.1	node	{}	2026-12-10 20:03:18.059
cmxhzif5f004vqc6l7p8hakiv	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.cancelled	DepositRequest	cmxhzif1d004nqc6lbow9exfw	\N	{"status": "CANCELLED"}	\N	172.23.0.1	node	{}	2026-12-10 20:03:18.196
cmxhzjy4l000aqc5jvhyyqkrl	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxhzjy440005qc5j0js63lym	\N	{"amount": "500", "status": "AWAITING_VERIFICATION", "reference": "DR-20261210-LQEIRY3"}	\N	172.23.0.1	node	{}	2026-12-10 20:04:29.445
cmxhzjyg6000jqc5jqrqyf8m2	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.verified	DepositRequest	cmxhzjy440005qc5j0js63lym	\N	{"status": "PENDING"}	\N	172.23.0.1	node	{}	2026-12-10 20:04:29.863
cmxhzjyx2000wqc5j30d10rfm	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxhzjywp000rqc5jwnovwa8q	\N	{"amount": "123", "status": "AWAITING_VERIFICATION", "reference": "DR-20261210-YJWUFXU"}	\N	172.23.0.1	node	{}	2026-12-10 20:04:30.471
cmxhzjz0t000zqc5jd2vopsi9	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.verified	DepositRequest	cmxhzjywp000rqc5jwnovwa8q	\N	{"status": "PENDING"}	\N	172.23.0.1	node	{}	2026-12-10 20:04:30.605
cmxhzjzs3001gqc5j86bukvid	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	account.restricted	ClientAccount	cmxg0z9q400bac49g7i1g0rbu	{"status": "ACTIVE"}	{"until": null, "status": "RESTRICTED", "reviewAt": null}	Test security hold	172.23.0.1	node	{cmxg0z9pr00b7c49gdtwhnhli}	2026-12-10 20:04:31.587
cmxhzk006001nqc5jf370n37k	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	account.restriction_lifted	ClientAccount	cmxg0z9q400bac49g7i1g0rbu	{"reason": "Test security hold", "status": "RESTRICTED"}	{"status": "ACTIVE"}	\N	172.23.0.1	node	{cmxg0z9pr00b7c49gdtwhnhli}	2026-12-10 20:04:31.878
cmxhzk0di0020qc5j56h7cgln	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxhzk0db001vqc5jhqok407s	\N	{"amount": "200", "status": "AWAITING_VERIFICATION", "reference": "DR-20261210-4NZ0KTX"}	\N	172.23.0.1	node	{}	2026-12-10 20:04:32.359
cmxhzk2al003rqc5jmdidbx8b	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-10 20:04:34.846
cmxhzk2qa003zqc5j3umtwiz9	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxhzk2m4003xqc5j1l9spqq1	{"id": "cmxhzk2m4003xqc5j1l9spqq1", "seq": "322", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:04:35.261Z", "direction": "CREDIT", "reference": "TX-20261210-RNY2UCO", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T20:04:35.213Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "c447b6da-1418-4a7b-a0ea-379829ece19c", "rejectionReason": null, "externalReference": null}	{"id": "cmxhzk2m4003xqc5j1l9spqq1", "seq": "322", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T20:04:35.388Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:04:35.261Z", "direction": "CREDIT", "reference": "TX-20261210-RNY2UCO", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T20:04:35.213Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "c447b6da-1418-4a7b-a0ea-379829ece19c", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-10 20:04:35.411
cmxhzk3100045qc5jjy6g86mk	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxhzk30w0044qc5jk5tt8qnh	\N	{"id": "cmxhzk30w0044qc5jk5tt8qnh", "seq": "323", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T20:04:35.792Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:04:35.793Z", "direction": "CREDIT", "reference": "TX-20261210-BGAMYR2", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T20:04:35.758Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-10 20:04:35.796
cmxhzk347004dqc5jg77lkm1h	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxhzk33y004aqc5jwlih8v0r	{"id": "cmxhzk30w0044qc5jk5tt8qnh", "seq": "323", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T20:04:35.792Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:04:35.793Z", "direction": "CREDIT", "reference": "TX-20261210-BGAMYR2", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T20:04:35.758Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxhzk33y004aqc5jwlih8v0r", "seq": "324", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T20:04:35.902Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:04:35.903Z", "direction": "DEBIT", "reference": "RV-20261210-XQT0X0D", "relatedId": "cmxhzk30w0044qc5jk5tt8qnh", "adminNotes": null, "occurredAt": "2026-12-10T20:04:35.902Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261210-BGAMYR2: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxhzk30w0044qc5jk5tt8qnh,cmxg0z7hk000ec49gw00ker8c}	2026-12-10 20:04:35.912
cmxhzk587004uqc5jt7veomyc	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft d5690a", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-10 20:04:38.648
cmxhzk4pt004jqc5jm3pxcy42	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxhzk4pp004iqc5j8d4prlw1	\N	{"id": "cmxhzk4pp004iqc5j8d4prlw1", "seq": "325", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T20:04:37.981Z", "accountId": "cmxg5d6cl002hpn66j201nxs0", "createdAt": "2026-12-10T20:04:37.982Z", "direction": "CREDIT", "reference": "TX-20261210-V703AVC", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T20:04:37.934Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-b8924123"}	\N	172.23.0.1	node	{cmxg5d6cl002hpn66j201nxs0}	2026-12-10 20:04:37.986
cmxhzk52k004tqc5j6uf1mhhc	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxhzk524004oqc5j4hsaarie	\N	{"amount": "300", "status": "AWAITING_VERIFICATION", "reference": "DR-20261210-PRKGSBH"}	\N	172.23.0.1	node	{}	2026-12-10 20:04:38.444
cmxhzk5bd004vqc5jy9gf2jfo	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft d5690a", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-10 20:04:38.762
cmxhzm0y5000aqc56zbvfqs38	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxhzm0xn0005qc566hii1p3j	\N	{"amount": "500", "status": "AWAITING_VERIFICATION", "reference": "DR-20261210-XBDJD2S"}	\N	172.23.0.1	node	{}	2026-12-10 20:06:06.413
cmxhzm191000jqc561r4rv0vc	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.verified	DepositRequest	cmxhzm0xn0005qc566hii1p3j	\N	{"status": "PENDING"}	\N	172.23.0.1	node	{}	2026-12-10 20:06:06.806
cmxhzm1po000wqc56h1h8xrkf	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxhzm1pf000rqc56q8lzi8at	\N	{"amount": "123", "status": "AWAITING_VERIFICATION", "reference": "DR-20261210-OPPENZA"}	\N	172.23.0.1	node	{}	2026-12-10 20:06:07.404
cmxhzm1t8000zqc566t3qbn68	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.verified	DepositRequest	cmxhzm1pf000rqc56q8lzi8at	\N	{"status": "PENDING"}	\N	172.23.0.1	node	{}	2026-12-10 20:06:07.532
cmxhzm2dc001gqc56bve5ciuq	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	account.restricted	ClientAccount	cmxg0z9q400bac49g7i1g0rbu	{"status": "ACTIVE"}	{"until": null, "status": "RESTRICTED", "reviewAt": null}	Test security hold	172.23.0.1	node	{cmxg0z9pr00b7c49gdtwhnhli}	2026-12-10 20:06:08.256
cmxhzm2iu001nqc56t9wgdr6m	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	account.restriction_lifted	ClientAccount	cmxg0z9q400bac49g7i1g0rbu	{"reason": "Test security hold", "status": "RESTRICTED"}	{"status": "ACTIVE"}	\N	172.23.0.1	node	{cmxg0z9pr00b7c49gdtwhnhli}	2026-12-10 20:06:08.454
cmxhzm2yf0020qc561zqs4drp	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.created	DepositRequest	cmxhzm2y2001vqc56bdwe7uwy	\N	{"amount": "200", "status": "AWAITING_VERIFICATION", "reference": "DR-20261210-TR0VEZA"}	\N	172.23.0.1	node	{}	2026-12-10 20:06:09.016
cmxhzm31z0023qc568rayfmne	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	deposit_request.cancelled	DepositRequest	cmxhzm2y2001vqc56bdwe7uwy	\N	{"status": "CANCELLED"}	\N	172.23.0.1	node	{}	2026-12-10 20:06:09.144
cmxhzm4yp003rqc56y9tgyq2k	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	client.unlocked	User	cmxg0zc5100nzc49gzg0l5c08	\N	\N	\N	172.23.0.1	node	{}	2026-12-10 20:06:11.618
cmxhzm5ag003yqc56ev8vw9ez	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.created_pending	FinancialTransaction	cmxhzm5ac003xqc564e9sz9a8	\N	{"id": "cmxhzm5ac003xqc564e9sz9a8", "seq": "326", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:06:12.036Z", "direction": "CREDIT", "reference": "TX-20261210-PDAUED9", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T20:06:12.000Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "790f9468-7455-4806-9832-a994c228149f", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-10 20:06:12.041
cmxhzm5e3003zqc56ygkaxnxi	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	transaction.approved	FinancialTransaction	cmxhzm5ac003xqc564e9sz9a8	{"id": "cmxhzm5ac003xqc564e9sz9a8", "seq": "326", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "PENDING_APPROVAL", "currency": "USD", "postedAt": null, "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:06:12.036Z", "direction": "CREDIT", "reference": "TX-20261210-PDAUED9", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T20:06:12.000Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "790f9468-7455-4806-9832-a994c228149f", "rejectionReason": null, "externalReference": null}	{"id": "cmxhzm5ac003xqc564e9sz9a8", "seq": "326", "type": "DEPOSIT", "amount": "6000.1234", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T20:06:12.164Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:06:12.036Z", "direction": "CREDIT", "reference": "TX-20261210-PDAUED9", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T20:06:12.000Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test deposit", "approvedById": "cmxg0z7ga0001c49gb05a8unn", "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "790f9468-7455-4806-9832-a994c228149f", "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-10 20:06:12.172
cmxhzm5qc0045qc56cviyjos3	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxhzm5q90044qc56lrmjc294	\N	{"id": "cmxhzm5q90044qc56lrmjc294", "seq": "327", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T20:06:12.608Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:06:12.609Z", "direction": "CREDIT", "reference": "TX-20261210-XVEHFT6", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T20:06:12.585Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-10 20:06:12.612
cmxhzm5ue004dqc56p3xpsbi2	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.reversed	FinancialTransaction	cmxhzm5u5004aqc56if26i4f5	{"id": "cmxhzm5q90044qc56lrmjc294", "seq": "327", "type": "BALANCE_CREDIT", "amount": "25", "isDemo": true, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T20:06:12.608Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:06:12.609Z", "direction": "CREDIT", "reference": "TX-20261210-XVEHFT6", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T20:06:12.585Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test credit", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	{"id": "cmxhzm5u5004aqc56if26i4f5", "seq": "328", "type": "REVERSAL", "amount": "25", "isDemo": true, "source": "CORRECTION", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T20:06:12.749Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:06:12.750Z", "direction": "DEBIT", "reference": "RV-20261210-ZV0LU5R", "relatedId": "cmxhzm5q90044qc56lrmjc294", "adminNotes": null, "occurredAt": "2026-12-10T20:06:12.749Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Reversal of TX-20261210-XVEHFT6: API test reversal", "approvedById": null, "rejectedById": null, "effectiveType": "BALANCE_CREDIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": null}	API test reversal	172.23.0.1	node	{cmxhzm5q90044qc56lrmjc294,cmxg0z7hk000ec49gw00ker8c}	2026-12-10 20:06:12.758
cmxhzm7m1004jqc560uxax6pw	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxhzm7lx004iqc56lenkan3x	\N	{"id": "cmxhzm7lx004iqc56lenkan3x", "seq": "329", "type": "DEPOSIT", "amount": "100", "isDemo": false, "source": "ADMIN_MANUAL", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T20:06:15.044Z", "accountId": "cmxg5d6cl002hpn66j201nxs0", "createdAt": "2026-12-10T20:06:15.045Z", "direction": "CREDIT", "reference": "TX-20261210-SF2DXEP", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T20:06:14.986Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "API test real deposit", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": null, "rejectionReason": null, "externalReference": "BANK-REF-bd012c3c"}	\N	172.23.0.1	node	{cmxg5d6cl002hpn66j201nxs0}	2026-12-10 20:06:15.049
cmxhzm8760051qc56hqyaeuer	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.review	DepositRequest	cmxhzm7zb004oqc56dxwrt497	{"id": "cmxhzm7zb004oqc56dxwrt497", "amount": "300", "status": "PENDING", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:06:15.527Z", "reference": "DR-20261210-0MI5TTE", "updatedAt": "2026-12-10T20:06:15.717Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "UNDER_REVIEW"}	\N	172.23.0.1	node	{}	2026-12-10 20:06:15.81
cmxhzm8860056qc5655v5s20w	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.approve	DepositRequest	cmxhzm7zb004oqc56dxwrt497	{"id": "cmxhzm7zb004oqc56dxwrt497", "amount": "300", "status": "UNDER_REVIEW", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:06:15.527Z", "reference": "DR-20261210-0MI5TTE", "updatedAt": "2026-12-10T20:06:15.806Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"note": "", "status": "APPROVED"}	\N	172.23.0.1	node	{}	2026-12-10 20:06:15.847
cmxhzm89b005bqc56l208sc0d	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	transaction.posted	FinancialTransaction	cmxhzm897005aqc5651x4i6rf	\N	{"id": "cmxhzm897005aqc5651x4i6rf", "seq": "330", "type": "DEPOSIT", "amount": "300", "isDemo": true, "source": "DEPOSIT_REQUEST", "status": "POSTED", "currency": "USD", "postedAt": "2026-12-10T20:06:15.883Z", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:06:15.884Z", "direction": "CREDIT", "reference": "TX-20261210-0R5RNMB", "relatedId": null, "adminNotes": null, "occurredAt": "2026-12-10T20:06:15.876Z", "createdById": "cmxg0z7gn0005c49gp98srwvt", "description": "Deposit request DR-20261210-0MI5TTE", "approvedById": null, "rejectedById": null, "effectiveType": "DEPOSIT", "idempotencyKey": "req:cmxhzm7zb004oqc56dxwrt497", "rejectionReason": null, "externalReference": "DEMO-BANK-93f619ff"}	\N	172.23.0.1	node	{cmxg0z7hk000ec49gw00ker8c}	2026-12-10 20:06:15.887
cmxhzm89x005jqc56enedrhj1	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	deposit_request.executed	DepositRequest	cmxhzm7zb004oqc56dxwrt497	{"id": "cmxhzm7zb004oqc56dxwrt497", "amount": "300", "status": "APPROVED", "userId": "cmxg0z7h3000bc49gc5bu0t6r", "currency": "USD", "accountId": "cmxg0z7hk000ec49gw00ker8c", "createdAt": "2026-12-10T20:06:15.527Z", "reference": "DR-20261210-0MI5TTE", "updatedAt": "2026-12-10T20:06:15.842Z", "clientNote": "api-test", "infoRequest": null, "completedTxId": null, "paymentMethodId": "cmxg0z4kh001rc4w4y152m29c", "rejectionReason": null}	{"txStatus": "POSTED", "completedTxId": "cmxhzm897005aqc5651x4i6rf"}	\N	172.23.0.1	node	{cmxhzm897005aqc5651x4i6rf}	2026-12-10 20:06:15.91
cmxhzm8dr005kqc56ogdzyr4k	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_saved	WebsiteSection	cmxg0z4es000yc4w47pn3w782	\N	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft ae1b74", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	172.23.0.1	node	{}	2026-12-10 20:06:16.047
cmxhzm8h2005lqc56x7r40kfv	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	cms.section.draft_discarded	WebsiteSection	cmxg0z4es000yc4w47pn3w782	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "Draft ae1b74", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}, "enabled": true, "sortOrder": 10}	\N	\N	172.23.0.1	node	{}	2026-12-10 20:06:16.166
\.


--
-- Data for Name: AuthToken; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."AuthToken" (id, "userId", kind, "tokenHash", "expiresAt", "usedAt", "createdAt") FROM stdin;
cmxg4rp27002ipl65xxrscnd2	cmxg4rp17002cpl6588y18mqi	PASSWORD_RESET	f9b0dc0770db50a6fe6e9aaa038611be7aabd5c12dd80af77423227e025daa2f	2026-12-09 13:54:56.67	\N	2026-12-09 12:54:56.671
cmxg4scbu005opl65mfelokh1	cmxg4scb3005ipl65sdfgrs61	PASSWORD_RESET	b5398392c28a085cff7273ff3cb98ac3925f7b7042718f2fef0502140951f9ed	2026-12-09 13:55:26.825	\N	2026-12-09 12:55:26.826
cmxg4tj5x002kpl5jtv8tnwj8	cmxg4tj4z002epl5js7skq5ok	PASSWORD_RESET	98d05437e2b048aeb28b54e25425c3c95c1c549740dfdc4443705b4d09c22aa5	2026-12-09 13:56:22.34	\N	2026-12-09 12:56:22.341
cmxg4ugbl001apl5wfw4zlh1l	cmxg4ugaf0014pl5wiiqxrxsz	PASSWORD_RESET	e019562559d0d815652ab1669c04c8590382a057adf0073d9f3f0867c762b3d2	2026-12-09 13:57:05.312	\N	2026-12-09 12:57:05.314
cmxg4v6zd002kpl5jaecpfk1t	cmxg4v6yk002epl5jtihlvgxf	PASSWORD_RESET	eacb914f79c4fd132999b73938f926b44fd0dc9ea4def384c4fb975b0ea370dd	2026-12-09 13:57:39.865	\N	2026-12-09 12:57:39.866
cmxg4vuel002kpl5jp6qw1r2t	cmxg4vudl002epl5jsg75sct9	PASSWORD_RESET	e85585878dc8adba5ae952e663614a205c7c73db18b79e8ceb508468d8463748	2026-12-09 13:58:10.22	\N	2026-12-09 12:58:10.221
cmxg4wlxv002kpl5jgi6ymx9h	cmxg4wlvl002epl5jgi6214ou	PASSWORD_RESET	06d278a29d51b4ab0a515167a9523df6c9cfe5dc64535686f8057b84a700bcf7	2026-12-09 13:58:45.906	\N	2026-12-09 12:58:45.908
cmxg4xdr3002kpl5w1ujx4qa4	cmxg4xdpz002epl5wory6j0p5	PASSWORD_RESET	3b8fa82354c34873eb593c1685ce3cebd88e134de20a94016001b9e42d4354fe	2026-12-09 13:59:21.95	\N	2026-12-09 12:59:21.951
cmxg4xzoz002kpl5jvvhpnzqm	cmxg4xzni002epl5j3lgsuqpo	PASSWORD_RESET	41d8c87ee24cecf4de7c541d8223e5d98ae5eef1a884f751f7f3b74192633fb3	2026-12-09 13:59:50.387	\N	2026-12-09 12:59:50.388
cmxg5d6d0002kpn66hc1sbnas	cmxg5d6ca002epn66wojh5jmv	PASSWORD_RESET	897c9e07aac53f16f98dcdfee69cd5f990a8b670c8f85746e6eb1db0a5c8c864	2026-12-09 14:11:38.868	\N	2026-12-09 13:11:38.868
\.


--
-- Data for Name: ClientAccount; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."ClientAccount" (id, "accountNumber", "userId", currency, status, "isDemo", label, "createdAt", "updatedAt", "depositEnabled", "restrictedAt", "restrictedById", "restrictionReason", "restrictionReviewAt", "restrictionUntil", "securityReviewDoneAt", "securityReviewRequired", "withdrawalEnabled") FROM stdin;
cmxg0z7hk000ec49gw00ker8c	DEMO-100001	cmxg0z7h3000bc49gc5bu0t6r	USD	ACTIVE	t	Demo account	2026-08-11 11:08:48.661	2026-12-09 11:08:48.681	t	\N	\N	\N	\N	\N	\N	f	t
cmxg0zc5c00o2c49gsahjcc90	DEMO-100003	cmxg0zc5100nzc49gzg0l5c08	USD	ACTIVE	t	Demo account	2026-07-12 11:08:48.661	2026-12-09 11:08:54.72	t	\N	\N	\N	\N	\N	\N	f	t
cmxg4rp1n002fpl65akvk61l0	FCP-74638596	cmxg4rp17002cpl6588y18mqi	USD	ACTIVE	f	\N	2026-12-09 12:54:56.651	2026-12-09 12:54:56.651	t	\N	\N	\N	\N	\N	\N	f	t
cmxg4scbe005lpl657hlaiqod	FCP-25926575	cmxg4scb3005ipl65sdfgrs61	USD	ACTIVE	f	\N	2026-12-09 12:55:26.81	2026-12-09 12:55:26.81	t	\N	\N	\N	\N	\N	\N	f	t
cmxg4tj5e002hpl5ju87j03zu	FCP-60863747	cmxg4tj4z002epl5js7skq5ok	USD	ACTIVE	f	\N	2026-12-09 12:56:22.323	2026-12-09 12:56:22.323	t	\N	\N	\N	\N	\N	\N	f	t
cmxg4ugay0017pl5w7wes0o06	FCP-76659735	cmxg4ugaf0014pl5wiiqxrxsz	USD	ACTIVE	f	\N	2026-12-09 12:57:05.291	2026-12-09 12:57:05.291	t	\N	\N	\N	\N	\N	\N	f	t
cmxg4v6yx002hpl5jla1ftbgm	FCP-19472122	cmxg4v6yk002epl5jtihlvgxf	USD	ACTIVE	f	\N	2026-12-09 12:57:39.849	2026-12-09 12:57:39.849	t	\N	\N	\N	\N	\N	\N	f	t
cmxg4vue0002hpl5j08z4wfs2	FCP-26583992	cmxg4vudl002epl5jsg75sct9	USD	ACTIVE	f	\N	2026-12-09 12:58:10.201	2026-12-09 12:58:10.201	t	\N	\N	\N	\N	\N	\N	f	t
cmxg4wlwv002hpl5j3v6go59e	FCP-52139232	cmxg4wlvl002epl5jgi6214ou	USD	ACTIVE	f	\N	2026-12-09 12:58:45.87	2026-12-09 12:58:45.87	t	\N	\N	\N	\N	\N	\N	f	t
cmxg4xdqg002hpl5wbhsis45l	FCP-66587769	cmxg4xdpz002epl5wory6j0p5	USD	ACTIVE	f	\N	2026-12-09 12:59:21.928	2026-12-09 12:59:21.928	t	\N	\N	\N	\N	\N	\N	f	t
cmxg4xzo8002hpl5jzsxps9ty	FCP-58545230	cmxg4xzni002epl5j3lgsuqpo	USD	ACTIVE	f	\N	2026-12-09 12:59:50.36	2026-12-09 12:59:50.36	t	\N	\N	\N	\N	\N	\N	f	t
cmxg5d6cl002hpn66j201nxs0	FCP-87365352	cmxg5d6ca002epn66wojh5jmv	USD	ACTIVE	f	\N	2026-12-09 13:11:38.853	2026-12-09 13:11:38.853	t	\N	\N	\N	\N	\N	\N	f	t
cmxg0z9q400bac49g7i1g0rbu	DEMO-100002	cmxg0z9pr00b7c49gdtwhnhli	EUR	ACTIVE	t	Demo account	2026-07-27 11:08:48.661	2026-12-10 20:06:08.45	t	\N	\N	\N	\N	\N	\N	f	t
\.


--
-- Data for Name: ClientProfile; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."ClientProfile" (id, "userId", phone, country, city, address, nationality, "dateOfBirth", "avatarId", "kycStatus", "adminNotes", "updatedAt") FROM stdin;
cmxg0z7h3000cc49gcck15g9j	cmxg0z7h3000bc49gc5bu0t6r	+974 5000 0001	QA		\N	\N	\N	\N	VERIFIED	\N	2026-12-09 11:08:48.663
cmxg0z9pr00b8c49gxfi8lr7z	cmxg0z9pr00b7c49gdtwhnhli	+962 7900 0002	JO		\N	\N	\N	\N	VERIFIED	\N	2026-12-09 11:08:51.567
cmxg0zc5100o0c49gw4vbfy51	cmxg0zc5100nzc49gzg0l5c08	+971 5000 0003	AE		\N	\N	\N	\N	VERIFIED	\N	2026-12-09 11:08:54.709
cmxg4rp17002dpl655uv7ez4a	cmxg4rp17002cpl6588y18mqi	\N	\N	\N	\N	\N	\N	\N	PENDING	\N	2026-12-09 12:54:56.635
cmxg4scb3005jpl65b4z18kd6	cmxg4scb3005ipl65sdfgrs61	\N	\N	\N	\N	\N	\N	\N	PENDING	\N	2026-12-09 12:55:26.799
cmxg4tj4z002fpl5je5b93ton	cmxg4tj4z002epl5js7skq5ok	\N	\N	\N	\N	\N	\N	\N	PENDING	\N	2026-12-09 12:56:22.307
cmxg4ugaf0015pl5wcq4onpv6	cmxg4ugaf0014pl5wiiqxrxsz	\N	\N	\N	\N	\N	\N	\N	PENDING	\N	2026-12-09 12:57:05.271
cmxg4v6yk002fpl5jvb1s8w6b	cmxg4v6yk002epl5jtihlvgxf	\N	\N	\N	\N	\N	\N	\N	PENDING	\N	2026-12-09 12:57:39.836
cmxg4vudm002fpl5jmln9nf0z	cmxg4vudl002epl5jsg75sct9	\N	\N	\N	\N	\N	\N	\N	PENDING	\N	2026-12-09 12:58:10.186
cmxg4wlvl002fpl5jf66t77ot	cmxg4wlvl002epl5jgi6214ou	\N	\N	\N	\N	\N	\N	\N	PENDING	\N	2026-12-09 12:58:45.825
cmxg4xdpz002fpl5w80mj7aei	cmxg4xdpz002epl5wory6j0p5	\N	\N	\N	\N	\N	\N	\N	PENDING	\N	2026-12-09 12:59:21.911
cmxg4xzni002fpl5j0cjvmw76	cmxg4xzni002epl5j3lgsuqpo	\N	\N	\N	\N	\N	\N	\N	PENDING	\N	2026-12-09 12:59:50.334
cmxg5d6ca002fpn66kzumiqem	cmxg5d6ca002epn66wojh5jmv	\N	\N	\N	\N	\N	\N	\N	PENDING	\N	2026-12-09 13:11:38.842
\.


--
-- Data for Name: ContactSubmission; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."ContactSubmission" (id, kind, name, email, phone, company, subject, message, status, ip, "handledById", "createdAt") FROM stdin;
cmxg4re500010pl651mtkryse	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello 9fb32be4	NEW	172.23.0.1	\N	2026-12-09 12:54:42.516
cmxg4s6ap004jpl652jw900xc	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello cafe0936	NEW	172.23.0.1	\N	2026-12-09 12:55:19.009
cmxg4tb490010pl5jieo2lxm6	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello cc2a57d4	NEW	172.23.0.1	\N	2026-12-09 12:56:11.913
cmxg4v2620010pl5jsasf41ls	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello 68ef16cc	NEW	172.23.0.1	\N	2026-12-09 12:57:33.626
cmxg4vpad0010pl5jzz1rofxw	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello 43a9830d	NEW	172.23.0.1	\N	2026-12-09 12:58:03.589
cmxg4we3h0010pl5jmncf5iho	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello 217e47de	NEW	172.23.0.1	\N	2026-12-09 12:58:35.742
cmxg4x8pd0010pl5wzlado79p	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello 78caff8b	NEW	172.23.0.1	\N	2026-12-09 12:59:15.41
cmxg4xua00010pl5j1qgvxxbl	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello 81ef7ec1	NEW	172.23.0.1	\N	2026-12-09 12:59:43.368
cmxg5d2r00010pn66xf8vfwzi	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello 52f144d7	NEW	172.23.0.1	\N	2026-12-09 13:11:34.188
cmxg5jefg0010pn56egdrcfjh	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello 1a4e1696	NEW	172.23.0.1	\N	2026-12-09 13:16:29.26
cmxg5jpfw0010pn56p7se6k51	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello f83cad97	NEW	172.23.0.1	\N	2026-12-09 13:16:43.532
cmxgm70it0010o06whxrt0o4l	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello 07ecc2ed	NEW	172.23.0.1	\N	2026-12-09 21:02:44.838
cmxgm9e2v0010o069zcbhno3b	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello d5c2239f	NEW	172.23.0.1	\N	2026-12-09 21:04:35.719
cmxhyqqfs0010qc6lyw1vyjwo	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello a347bbac	NEW	172.23.0.1	\N	2026-12-10 19:41:46.457
cmxhzk1ig0034qc5jottzlgnj	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello 1ff092d1	NEW	172.23.0.1	\N	2026-12-10 20:04:33.833
cmxhzm46r0034qc561xp2mh2q	SUPPORT	API Test	t@example.test	\N	\N	Support request	hello 4eb3196f	NEW	172.23.0.1	\N	2026-12-10 20:06:10.611
\.


--
-- Data for Name: DepositRequest; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."DepositRequest" (id, reference, "accountId", "userId", amount, currency, "paymentMethodId", "clientNote", status, "infoRequest", "rejectionReason", "completedTxId", "createdAt", "updatedAt") FROM stdin;
cmxg0zc4j00ntc49gs4ype1vt	DR-DEMO-11	cmxg0z9q400bac49g7i1g0rbu	cmxg0z9pr00b7c49gdtwhnhli	2000.0000	EUR	cmxg0z4kg001nc4w4usumc8qt	Transfer sent today (Demo)	PENDING	\N	\N	\N	2026-12-09 11:08:54.691	2026-12-09 11:08:54.691
cmxg0zeme012bc49gay9mbqb1	DR-DEMO-21	cmxg0zc5c00o2c49gsahjcc90	cmxg0zc5100nzc49gzg0l5c08	2000.0000	USD	cmxg0z4kg001nc4w4usumc8qt	Transfer sent today (Demo)	PENDING	\N	\N	\N	2026-12-09 11:08:57.927	2026-12-09 11:08:57.927
cmxhzjy440005qc5j0js63lym	DR-20261210-LQEIRY3	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	500.0000	USD	cmxg0z4kh001rc4w4y152m29c	test · Ref: EXT-1	CANCELLED	\N	\N	\N	2026-12-10 20:04:29.429	2026-12-10 20:04:29.857
cmxg4rsfe002qpl654rpxd2se	DR-20261209-PVVVM8I	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	COMPLETED	\N	\N	cmxg4rsx10037pl65wpy7257a	2026-12-09 12:55:01.034	2026-12-09 12:55:01.744
cmxhzjywp000rqc5jwnovwa8q	DR-20261210-YJWUFXU	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	123.0000	USD	cmxg0z4kh001rc4w4y152m29c	\N	CANCELLED	\N	\N	\N	2026-12-10 20:04:30.457	2026-12-10 20:04:30.601
cmxg4sd3h005wpl65loewayb1	DR-20261209-DHBFMNA	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	APPROVED	\N	\N	\N	2026-12-09 12:55:27.821	2026-12-09 12:55:27.964
cmxhzk0db001vqc5jhqok407s	DR-20261210-4NZ0KTX	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	200.0000	USD	cmxg0z4kh001rc4w4y152m29c	\N	CANCELLED	\N	\N	\N	2026-12-10 20:04:32.352	2026-12-10 20:04:32.508
cmxg4tk1x002spl5jjs56c8yu	DR-20261209-LEEJF90	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	APPROVED	\N	\N	\N	2026-12-09 12:56:23.493	2026-12-09 12:56:23.738
cmxhzk524004oqc5j4hsaarie	DR-20261210-PRKGSBH	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	CANCELLED	\N	\N	\N	2026-12-10 20:04:38.428	2026-12-10 20:04:38.428
cmxg4uh8c001ipl5wp2rczfdz	DR-20261209-LEOFX4R	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	APPROVED	\N	\N	\N	2026-12-09 12:57:06.492	2026-12-09 12:57:06.754
cmxhzm0xn0005qc566hii1p3j	DR-20261210-XBDJD2S	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	500.0000	USD	cmxg0z4kh001rc4w4y152m29c	test · Ref: EXT-1	CANCELLED	\N	\N	\N	2026-12-10 20:06:06.395	2026-12-10 20:06:06.8
cmxg4v7oj002spl5j73978ndd	DR-20261209-NXZZYR0	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	COMPLETED	\N	\N	cmxg4v7vb0039pl5j0hpt913s	2026-12-09 12:57:40.771	2026-12-09 12:57:41.053
cmxhzm1pf000rqc56q8lzi8at	DR-20261210-OPPENZA	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	123.0000	USD	cmxg0z4kh001rc4w4y152m29c	\N	CANCELLED	\N	\N	\N	2026-12-10 20:06:07.395	2026-12-10 20:06:07.53
cmxhzm2y2001vqc56bdwe7uwy	DR-20261210-TR0VEZA	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	200.0000	USD	cmxg0z4kh001rc4w4y152m29c	\N	CANCELLED	\N	\N	\N	2026-12-10 20:06:09.002	2026-12-10 20:06:09.138
cmxg4vv3v002spl5j8nmemtf2	DR-20261209-RL90EEO	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	COMPLETED	\N	\N	cmxg4vva40039pl5jbprigbve	2026-12-09 12:58:11.131	2026-12-09 12:58:11.419
cmxg4wnlo002spl5j8uuevvpb	DR-20261209-XLRLEEY	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	COMPLETED	\N	\N	cmxg4wnx30039pl5jzv014006	2026-12-09 12:58:48.061	2026-12-09 12:58:48.529
cmxhzm7zb004oqc56dxwrt497	DR-20261210-0MI5TTE	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	COMPLETED	\N	\N	cmxhzm897005aqc5651x4i6rf	2026-12-10 20:06:15.527	2026-12-10 20:06:15.907
cmxg4xejm002spl5wq5im6t4o	DR-20261209-HDQ5FKY	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	COMPLETED	\N	\N	cmxg4xesk0039pl5wnoft2uqi	2026-12-09 12:59:22.978	2026-12-09 12:59:23.358
cmxg4y0fc002spl5jjnozx9g5	DR-20261209-ISUAVIE	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	COMPLETED	\N	\N	cmxg4y0t00039pl5j1hy4y03l	2026-12-09 12:59:51.336	2026-12-09 12:59:51.882
cmxg5d6xt002spn664s8k5pmx	DR-20261209-RC6T8LB	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	COMPLETED	\N	\N	cmxg5d7320039pn66onnwdpay	2026-12-09 13:11:39.617	2026-12-09 13:11:39.832
cmxg5jhyj002kpn56gbd3ta76	DR-20261209-0JSGVD8	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	COMPLETED	\N	\N	cmxg5ji3f0031pn5627btv4rt	2026-12-09 13:16:33.835	2026-12-09 13:16:34.037
cmxg5jsv2002kpn56xahszo7b	DR-20261209-JVIWX7Y	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	COMPLETED	\N	\N	cmxg5jt010031pn563ona3fkq	2026-12-09 13:16:47.966	2026-12-09 13:16:48.166
cmxgm779b002ko06w7xjivupm	DR-20261209-MPVBLLO	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	COMPLETED	\N	\N	cmxgm77io0031o06wylrudlek	2026-12-09 21:02:53.567	2026-12-09 21:02:53.946
cmxgm9v3a002ko069280ebb56	DR-20261209-LICAYSI	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	COMPLETED	\N	\N	cmxgm9vde0031o069w3lj68m5	2026-12-09 21:04:57.766	2026-12-09 21:04:58.181
cmxg0z9or00b1c49g98ux4e10	DR-DEMO-01	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	2000.0000	USD	cmxg0z4kg001nc4w4usumc8qt	Transfer sent today (Demo)	CANCELLED	\N	\N	\N	2026-12-09 11:08:51.531	2026-12-09 11:08:51.531
cmxhyxla4002kqc6lyvyry2w5	DR-20261210-ZGLAMCI	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	300.0000	USD	cmxg0z4kh001rc4w4y152m29c	api-test	CANCELLED	\N	\N	\N	2026-12-10 19:47:06.364	2026-12-10 19:47:06.364
cmxhzibdi002xqc6lejf9c05m	DR-20261210-1WOOCRZ	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	500.0000	USD	cmxg0z4kh001rc4w4y152m29c	test · Ref: EXT-1	CANCELLED	\N	\N	\N	2026-12-10 20:03:13.303	2026-12-10 20:03:14.023
cmxhzicfl003jqc6l4tvsl85p	DR-20261210-GUU4MHE	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	123.0000	USD	cmxg0z4kh001rc4w4y152m29c	\N	CANCELLED	\N	\N	\N	2026-12-10 20:03:14.673	2026-12-10 20:03:14.873
cmxhzif1d004nqc6lbow9exfw	DR-20261210-KZXXO0K	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	200.0000	USD	cmxg0z4kh001rc4w4y152m29c	\N	CANCELLED	\N	\N	\N	2026-12-10 20:03:18.049	2026-12-10 20:03:18.192
\.


--
-- Data for Name: Faq; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."Faq" (id, "questionAr", "questionEn", "answerAr", "answerEn", category, "sortOrder", "isActive") FROM stdin;
cmxg0z4mh001yc4w43o9heyag	كيف أفتح حسابًا؟	How do I open an account?	اضغط «فتح حساب» وأدخل بياناتك وأكّد بريدك الإلكتروني. يراجع فريقنا الحساب ثم يفعّله.	Click “Open account”, enter your details and confirm your e-mail. Our team reviews the account and then activates it.	general	0	t
cmxg0z4mi001zc4w4ytt0d9lu	متى يظهر الإيداع في رصيدي؟	When does a deposit show in my balance?	بعد أن يتحقق الفريق المالي من وصول المبلغ ويسجّل العملية. تقديم الطلب أو الموافقة عليه لا يغيّر الرصيد.	Once the finance team confirms the funds arrived and records the transaction. Submitting or approving a request does not change the balance.	general	1	t
cmxg0z4mi0020c4w42lp9dhyc	كيف أفعّل التحقق بخطوتين؟	How do I enable two-factor authentication?	من لوحة العميل > الأمان، امسح رمز QR بتطبيق مصادقة وأدخل الرمز المكوّن من 6 أرقام.	In the client dashboard > Security, scan the QR code with an authenticator app and enter the 6-digit code.	general	2	t
cmxg0z4mi0021c4w42y52id7r	هل يمكنني تنزيل كشف حسابي؟	Can I download my statement?	نعم، بصيغة PDF أو Excel أو طباعته مباشرة من سجل العمليات.	Yes, as PDF or Excel, or print it straight from the transaction history.	general	3	t
\.


--
-- Data for Name: FinancialAdjustment; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."FinancialAdjustment" (id, kind, "originalTxId", "correctionTxId", reason, "createdById", "createdAt") FROM stdin;
cmxg4rlhn0026pl6542lwxdoa	REVERSAL	cmxg4rlc8001ypl655tlpzx7c	cmxg4rlhj0024pl65315cmp8q	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-09 12:54:52.043
cmxg4s7y2005cpl65dt0nlpt7	REVERSAL	cmxg4s7s50054pl65kty8o6lv	cmxg4s7xu005apl6541w4j9po	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-09 12:55:21.147
cmxg4tg450028pl5jvq2fiwmn	REVERSAL	cmxg4tfyh0020pl5jj9l28470	cmxg4tg3y0026pl5j8oy50aaz	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-09 12:56:18.389
cmxg4v4ho0028pl5j1354ipxj	REVERSAL	cmxg4v4d50020pl5jkhcqmaaa	cmxg4v4hj0026pl5jb4fwdzp7	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-09 12:57:36.636
cmxg4vrxy0028pl5jarmq912b	REVERSAL	cmxg4vrt60020pl5jg3ws3x20	cmxg4vrxs0026pl5jv0a72hj4	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-09 12:58:07.03
cmxg4wgzy0028pl5jg88hef9m	REVERSAL	cmxg4wguy0020pl5j5jtu5t9g	cmxg4wgzs0026pl5jrviojkxf	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-09 12:58:39.503
cmxg4xayw0028pl5wv1k89a1w	REVERSAL	cmxg4xaub0020pl5wfzbvesxx	cmxg4xayp0026pl5wjjlw142g	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-09 12:59:18.345
cmxg4xx5r0028pl5jj6jrzaoz	REVERSAL	cmxg4xx1z0020pl5jcuia20zz	cmxg4xx5m0026pl5jsi9dk2lt	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-09 12:59:47.103
cmxg5d4hm0028pn668fs9bdc6	REVERSAL	cmxg5d4e80020pn66fufa6ynk	cmxg5d4hh0026pn66w8htd207	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-09 13:11:36.442
cmxg5jg2t0028pn56wnk2jq2r	REVERSAL	cmxg5jfzn0020pn56k3n9bp0g	cmxg5jg2q0026pn562upqkd0w	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-09 13:16:31.397
cmxg5jqze0028pn5652xho0y2	REVERSAL	cmxg5jqwj0020pn56kmcc5728	cmxg5jqzb0026pn56cwwzzb1u	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-09 13:16:45.531
cmxgm73yp0028o06wh9trtoym	REVERSAL	cmxgm73sa0020o06wfsneel2x	cmxgm73yk0026o06wlabg814d	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-09 21:02:49.297
cmxgm9l7c0028o069lzk1zo10	REVERSAL	cmxgm9ka90020o069407z0spj	cmxgm9l6c0026o069onwg28b0	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-09 21:04:44.951
cmxhyqsdy0028qc6lchabgakt	REVERSAL	cmxhyqs980020qc6lpf5a4m1s	cmxhyqsdt0026qc6l7u9etcj1	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-10 19:41:48.982
cmxhzk343004cqc5j6vdjx9c2	REVERSAL	cmxhzk30w0044qc5jk5tt8qnh	cmxhzk33y004aqc5jwlih8v0r	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-10 20:04:35.907
cmxhzm5uc004cqc56jr0vnr1t	REVERSAL	cmxhzm5q90044qc56lrmjc294	cmxhzm5u5004aqc56if26i4f5	API test reversal	cmxg0z7gn0005c49gp98srwvt	2026-12-10 20:06:12.756
\.


--
-- Data for Name: FinancialDocument; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."FinancialDocument" (id, "storageKey", "originalName", "mimeType", size, sha256, "transactionId", "depositRequestId", "withdrawalRequestId", "uploadedById", "createdAt") FROM stdin;
\.


--
-- Data for Name: FinancialTransaction; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."FinancialTransaction" (id, seq, reference, "accountId", type, "effectiveType", direction, amount, currency, status, "occurredAt", "postedAt", description, source, "externalReference", "idempotencyKey", "relatedId", "isDemo", "adminNotes", "createdById", "approvedById", "rejectedById", "rejectionReason", "createdAt") FROM stdin;
cmxg0z7jt000gc49gcnnx4t0f	1	TX-20261209-8VBTJR3	cmxg0z7hk000ec49gw00ker8c	OPENING_BALANCE	OPENING_BALANCE	CREDIT	25000.0000	USD	POSTED	2026-08-11 12:08:48.661	2026-12-09 11:08:48.759	Opening balance (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:48.762
cmxg0z7me000lc49gcmzx1ynz	2	TX-20261209-AEN0SKL	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	156.2500	USD	POSTED	2026-08-13 08:06:00	2026-12-09 11:08:48.853	Closed position profit (Demo)	DEMO_SEED	DEMO-757466673	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:48.854
cmxg0z7ni000qc49g75npr41q	3	TX-20261209-CCPNOGM	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	268.6100	USD	POSTED	2026-08-17 08:48:00	2026-12-09 11:08:48.892	Closed position profit (Demo)	DEMO_SEED	DEMO-258402761	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:48.894
cmxg0z7ou000vc49gabkzgr2d	4	TX-20261209-MLCDG3C	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	110.2600	USD	POSTED	2026-08-18 08:47:00	2026-12-09 11:08:48.94	Closed position profit (Demo)	DEMO_SEED	DEMO-849832190	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:48.942
cmxg0z7q50010c49gfmldxmdd	5	TX-20261209-HUJOQJA	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	339.4300	USD	POSTED	2026-08-19 08:07:00	2026-12-09 11:08:48.987	Closed position loss (Demo)	DEMO_SEED	DEMO-351455776	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:48.989
cmxg0z7r80015c49gm72uhm0t	6	TX-20261209-BBRZYFL	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	320.4100	USD	POSTED	2026-08-20 08:41:00	2026-12-09 11:08:49.026	Closed position profit (Demo)	DEMO_SEED	DEMO-805030670	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.028
cmxg0z7sb001ac49gcslcni8l	7	TX-20261209-RNUHBTV	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	303.9100	USD	POSTED	2026-08-25 08:35:00	2026-12-09 11:08:49.065	Closed position loss (Demo)	DEMO_SEED	DEMO-202185413	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.067
cmxg0z7tc001fc49gjkpqvtru	8	TX-20261209-305GTEE	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	373.1600	USD	POSTED	2026-08-26 08:40:00	2026-12-09 11:08:49.103	Closed position loss (Demo)	DEMO_SEED	DEMO-425241365	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.105
cmxg0z7ug001kc49gm0v12leg	9	TX-20261209-ZOU1KGD	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	136.4900	USD	POSTED	2026-08-27 08:39:00	2026-12-09 11:08:49.143	Closed position profit (Demo)	DEMO_SEED	DEMO-22464594	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.145
cmxg0z7vj001pc49gpitpmqub	10	TX-20261209-HRQAQXX	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	62.0700	USD	POSTED	2026-09-01 08:04:00	2026-12-09 11:08:49.181	Closed position profit (Demo)	DEMO_SEED	DEMO-161179653	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.183
cmxg0z7wk001uc49gbxihe5o6	11	TX-20261209-NOVJCY6	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	413.1300	USD	POSTED	2026-09-02 08:41:00	2026-12-09 11:08:49.219	Closed position loss (Demo)	DEMO_SEED	DEMO-495300055	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.221
cmxg0z802001zc49g4bqlp1ha	12	TX-20261209-LP7E213	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	447.4200	USD	POSTED	2026-09-07 08:25:00	2026-12-09 11:08:49.344	Closed position profit (Demo)	DEMO_SEED	DEMO-722411194	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.346
cmxg0z81t0024c49g9iv6kdog	13	TX-20261209-ZNRLBHM	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	203.8300	USD	POSTED	2026-09-09 08:57:00	2026-12-09 11:08:49.407	Closed position loss (Demo)	DEMO_SEED	DEMO-627450717	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.409
cmxg0z8320029c49gr61p82qd	14	TX-20261209-I0QSEYJ	cmxg0z7hk000ec49gw00ker8c	COMMISSION	COMMISSION	DEBIT	24.7800	USD	POSTED	2026-09-09 07:39:00	2026-12-09 11:08:49.453	Trading commission (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.454
cmxg0z845002ec49gjqikhune	15	TX-20261209-40HTZ5O	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	198.4100	USD	POSTED	2026-09-14 08:53:00	2026-12-09 11:08:49.492	Closed position profit (Demo)	DEMO_SEED	DEMO-236285456	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.494
cmxg0z85a002jc49gdkxtkjji	16	TX-20261209-4FKSAIP	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	366.4000	USD	POSTED	2026-09-16 08:56:00	2026-12-09 11:08:49.533	Closed position profit (Demo)	DEMO_SEED	DEMO-136193415	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.535
cmxg0z86g002oc49g0o7v2h58	17	TX-20261209-GHOWM70	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	175.5800	USD	POSTED	2026-09-20 08:05:00	2026-12-09 11:08:49.574	Closed position profit (Demo)	DEMO_SEED	DEMO-209555672	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.576
cmxg0z87k002tc49gf6zqszp0	18	TX-20261209-KHFXFCI	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	186.2000	USD	POSTED	2026-09-22 08:50:00	2026-12-09 11:08:49.615	Closed position profit (Demo)	DEMO_SEED	DEMO-351934272	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.617
cmxg0z88q002yc49geqmjft9g	19	TX-20261209-MAMVQJM	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	436.3100	USD	POSTED	2026-09-23 08:12:00	2026-12-09 11:08:49.656	Closed position loss (Demo)	DEMO_SEED	DEMO-731116796	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.658
cmxg0z89w0033c49grjnisbqi	20	TX-20261209-ES0G8BH	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	76.0100	USD	POSTED	2026-09-24 08:44:00	2026-12-09 11:08:49.699	Closed position profit (Demo)	DEMO_SEED	DEMO-184754929	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.701
cmxg0z8b10038c49gd6ynzzpb	21	TX-20261209-CFPHVUC	cmxg0z7hk000ec49gw00ker8c	COMMISSION	COMMISSION	DEBIT	19.5500	USD	POSTED	2026-09-24 07:46:00	2026-12-09 11:08:49.739	Trading commission (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.741
cmxg0z8c7003dc49gxijgp4gw	22	TX-20261209-LSHB1I0	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	106.9700	USD	POSTED	2026-09-27 08:46:00	2026-12-09 11:08:49.781	Closed position loss (Demo)	DEMO_SEED	DEMO-573622124	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.783
cmxg0z8dr003ic49gdaiivg6b	23	TX-20261209-NCMFG0S	cmxg0z7hk000ec49gw00ker8c	WITHDRAWAL	WITHDRAWAL	DEBIT	541.3500	USD	POSTED	2026-09-28 12:02:00	2026-12-09 11:08:49.837	Withdrawal to bank account (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.839
cmxg0z8ez003nc49gkx2f9nmm	24	TX-20261209-XVUJ900	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	47.4600	USD	POSTED	2026-09-30 08:06:00	2026-12-09 11:08:49.882	Closed position loss (Demo)	DEMO_SEED	DEMO-803954876	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.883
cmxg0z8g5003sc49g712ujs69	25	TX-20261209-VIYOWNU	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	266.3000	USD	POSTED	2026-10-01 08:25:00	2026-12-09 11:08:49.924	Closed position loss (Demo)	DEMO_SEED	DEMO-300312169	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.925
cmxg0z8h8003xc49gqvhprxdp	26	TX-20261209-PLL03YM	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	85.1400	USD	POSTED	2026-10-04 08:24:00	2026-12-09 11:08:49.963	Closed position loss (Demo)	DEMO_SEED	DEMO-39609033	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.964
cmxg0z8i20042c49g5j1cgiol	27	TX-20261209-EUKICG5	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	345.0500	USD	POSTED	2026-10-05 08:22:00	2026-12-09 11:08:49.993	Closed position profit (Demo)	DEMO_SEED	DEMO-779239016	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:49.994
cmxg0z8iz0047c49gi96jnggr	28	TX-20261209-H7CCM7U	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	285.0500	USD	POSTED	2026-10-06 08:43:00	2026-12-09 11:08:50.026	Closed position profit (Demo)	DEMO_SEED	DEMO-407774498	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.028
cmxg0z8jt004cc49gi74i25o5	29	TX-20261209-ET5EE3F	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	392.5700	USD	POSTED	2026-10-07 08:08:00	2026-12-09 11:08:50.056	Closed position profit (Demo)	DEMO_SEED	DEMO-615211582	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.057
cmxg0z8kq004hc49gkn39rraz	30	TX-20261209-3900D2S	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	171.8500	USD	POSTED	2026-10-08 08:54:00	2026-12-09 11:08:50.089	Closed position profit (Demo)	DEMO_SEED	DEMO-824599253	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.09
cmxg0z8lz004mc49gj98e3bhr	31	TX-20261209-1ES3GKT	cmxg0z7hk000ec49gw00ker8c	WITHDRAWAL	WITHDRAWAL	DEBIT	844.6700	USD	POSTED	2026-10-11 12:42:00	2026-12-09 11:08:50.133	Withdrawal to bank account (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.135
cmxg0z8mv004rc49gztols8ex	32	TX-20261209-IVQBDYW	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	263.7100	USD	POSTED	2026-10-12 08:36:00	2026-12-09 11:08:50.166	Closed position profit (Demo)	DEMO_SEED	DEMO-120864617	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.168
cmxg0z8ns004wc49g2tqswi8o	33	TX-20261209-S06VRBG	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	244.3600	USD	POSTED	2026-10-13 08:23:00	2026-12-09 11:08:50.199	Closed position loss (Demo)	DEMO_SEED	DEMO-418329060	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.2
cmxg0z8ov0051c49gnybpbkok	34	TX-20261209-MTLITRE	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	145.3400	USD	POSTED	2026-10-14 08:55:00	2026-12-09 11:08:50.238	Closed position profit (Demo)	DEMO_SEED	DEMO-146451554	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.239
cmxg0z8pu0056c49goywbkfis	35	TX-20261209-MK0HIW5	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	401.5100	USD	POSTED	2026-10-15 08:35:00	2026-12-09 11:08:50.273	Closed position profit (Demo)	DEMO_SEED	DEMO-639431926	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.274
cmxg0z8qv005bc49gbk912y43	36	TX-20261209-24CKER5	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	427.0400	USD	POSTED	2026-10-18 08:07:00	2026-12-09 11:08:50.31	Closed position profit (Demo)	DEMO_SEED	DEMO-386805223	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.311
cmxg0z8rt005gc49g6frfwza8	37	TX-20261209-ZAFHCCC	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	143.5900	USD	POSTED	2026-10-20 08:35:00	2026-12-09 11:08:50.343	Closed position profit (Demo)	DEMO_SEED	DEMO-559532383	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.345
cmxg0z8sq005lc49gck68522e	38	TX-20261209-ZI0KVUV	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	32.2900	USD	POSTED	2026-10-21 08:51:00	2026-12-09 11:08:50.377	Closed position profit (Demo)	DEMO_SEED	DEMO-571946598	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.378
cmxg0z8tm005qc49gk7peg1qo	39	TX-20261209-QJKEBQQ	cmxg0z7hk000ec49gw00ker8c	COMMISSION	COMMISSION	DEBIT	17.8400	USD	POSTED	2026-10-21 07:39:00	2026-12-09 11:08:50.409	Trading commission (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.411
cmxg0z8uj005vc49gb0lvux5q	40	TX-20261209-H5RQ1D4	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	328.7300	USD	POSTED	2026-10-22 08:38:00	2026-12-09 11:08:50.442	Closed position profit (Demo)	DEMO_SEED	DEMO-9640285	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.443
cmxg0z8vj0060c49gkkhuea13	41	TX-20261209-Q0UCKIZ	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	299.8500	USD	POSTED	2026-10-25 08:25:00	2026-12-09 11:08:50.477	Closed position loss (Demo)	DEMO_SEED	DEMO-878403480	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.479
cmxg0z8wg0065c49g5o3pr5x1	42	TX-20261209-5EYJ5FW	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	429.5200	USD	POSTED	2026-10-27 08:47:00	2026-12-09 11:08:50.511	Closed position loss (Demo)	DEMO_SEED	DEMO-158781795	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.513
cmxg0z8xe006ac49g2gxiqvir	43	TX-20261209-JIPX2QF	cmxg0z7hk000ec49gw00ker8c	COMMISSION	COMMISSION	DEBIT	8.5400	USD	POSTED	2026-10-27 07:43:00	2026-12-09 11:08:50.544	Trading commission (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.546
cmxg0z8yd006fc49glq9m5ws7	44	TX-20261209-1F01YHD	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	179.4000	USD	POSTED	2026-10-29 08:15:00	2026-12-09 11:08:50.58	Closed position profit (Demo)	DEMO_SEED	DEMO-902920473	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.581
cmxg0z8z9006kc49gt1tu3fuq	45	TX-20261209-LB6IVYS	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	291.5200	USD	POSTED	2026-11-01 08:34:00	2026-12-09 11:08:50.612	Closed position profit (Demo)	DEMO_SEED	DEMO-353595222	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.613
cmxg0z90a006pc49gw4ku8ofo	46	TX-20261209-01QAV3Y	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	1219.7400	USD	POSTED	2026-11-02 10:26:00	2026-12-09 11:08:50.649	Bank transfer deposit (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.65
cmxg0z915006uc49gg4dmk4f1	47	TX-20261209-VT9PIOG	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	132.6700	USD	POSTED	2026-11-03 08:47:00	2026-12-09 11:08:50.68	Closed position loss (Demo)	DEMO_SEED	DEMO-419358243	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.682
cmxg0z923006zc49gjzj2ckuf	48	TX-20261209-ECO0NXL	cmxg0z7hk000ec49gw00ker8c	COMMISSION	COMMISSION	DEBIT	16.8200	USD	POSTED	2026-11-04 07:36:00	2026-12-09 11:08:50.714	Trading commission (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.715
cmxg0z9330074c49gi1kaf6n7	49	TX-20261209-JNI0GC1	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	256.1800	USD	POSTED	2026-11-08 08:01:00	2026-12-09 11:08:50.75	Closed position loss (Demo)	DEMO_SEED	DEMO-712668389	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.752
cmxg0z9400079c49g9r13rfu0	50	TX-20261209-0MPTX3A	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	259.2200	USD	POSTED	2026-11-09 08:28:00	2026-12-09 11:08:50.783	Closed position loss (Demo)	DEMO_SEED	DEMO-644556654	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.785
cmxg0z950007ec49gvf41ib9y	51	TX-20261209-MXTDSJC	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	43.8700	USD	POSTED	2026-11-11 08:30:00	2026-12-09 11:08:50.819	Closed position loss (Demo)	DEMO_SEED	DEMO-617758837	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.82
cmxg0z95z007jc49gio4234jc	52	TX-20261209-IPULWOA	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	94.8700	USD	POSTED	2026-11-12 08:39:00	2026-12-09 11:08:50.854	Closed position loss (Demo)	DEMO_SEED	DEMO-957311110	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.855
cmxg0z96x007oc49ge6zpptz5	53	TX-20261209-HDHBJK1	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	347.0200	USD	POSTED	2026-11-15 08:26:00	2026-12-09 11:08:50.887	Closed position loss (Demo)	DEMO_SEED	DEMO-576187915	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.889
cmxg0z97w007tc49g4c9jgu57	54	TX-20261209-P0QIOOU	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	41.6800	USD	POSTED	2026-11-18 08:26:00	2026-12-09 11:08:50.923	Closed position loss (Demo)	DEMO_SEED	DEMO-196968535	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.925
cmxg0z98t007yc49ggiy6guv5	55	TX-20261209-6XQR24M	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	358.8300	USD	POSTED	2026-11-19 08:40:00	2026-12-09 11:08:50.956	Closed position profit (Demo)	DEMO_SEED	DEMO-637530697	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.958
cmxg0z99z0083c49ghlmequbl	56	TX-20261209-S7HX6WF	cmxg0z7hk000ec49gw00ker8c	WITHDRAWAL	WITHDRAWAL	DEBIT	831.2500	USD	POSTED	2026-11-19 12:09:00	2026-12-09 11:08:50.998	Withdrawal to bank account (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:50.999
cmxg0z9b00088c49gcjr2hxon	57	TX-20261209-YOFIU8H	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	431.0900	USD	POSTED	2026-11-22 08:45:00	2026-12-09 11:08:51.035	Closed position profit (Demo)	DEMO_SEED	DEMO-421248358	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.036
cmxg0z9by008dc49goczy4398	58	TX-20261209-P5HB9VU	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	140.6200	USD	POSTED	2026-11-23 08:21:00	2026-12-09 11:08:51.069	Closed position loss (Demo)	DEMO_SEED	DEMO-432484155	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.071
cmxg0z9cw008ic49gwdrzznu5	59	TX-20261209-GJUD3H4	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	368.7200	USD	POSTED	2026-11-24 08:08:00	2026-12-09 11:08:51.103	Closed position loss (Demo)	DEMO_SEED	DEMO-972954065	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.104
cmxg0z9e0008nc49gz1z26wbl	60	TX-20261209-5SX10L8	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	394.0100	USD	POSTED	2026-11-25 08:58:00	2026-12-09 11:08:51.142	Closed position profit (Demo)	DEMO_SEED	DEMO-595280237	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.144
cmxg0z9ey008sc49gkcrvjabq	61	TX-20261209-R0BGD2I	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	282.1000	USD	POSTED	2026-11-26 08:20:00	2026-12-09 11:08:51.177	Closed position loss (Demo)	DEMO_SEED	DEMO-788422978	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.178
cmxg0z9fx008xc49g12e5jxc2	62	TX-20261209-HJ5BQYU	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	229.0300	USD	POSTED	2026-11-29 08:18:00	2026-12-09 11:08:51.212	Closed position loss (Demo)	DEMO_SEED	DEMO-167865120	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.213
cmxg0z9gw0092c49gzbwy3933	63	TX-20261209-DBQ0ESB	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	246.3000	USD	POSTED	2026-11-30 08:53:00	2026-12-09 11:08:51.247	Closed position loss (Demo)	DEMO_SEED	DEMO-852630901	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.249
cmxg0z9hu0097c49gsvm978p0	64	TX-20261209-SRMZ6P8	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	388.6600	USD	POSTED	2026-12-07 08:16:00	2026-12-09 11:08:51.28	Closed position profit (Demo)	DEMO_SEED	DEMO-550514034	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.282
cmxg0z9it009cc49g3c9tsbcr	65	TX-20261209-CKR7PL5	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	350.0200	USD	POSTED	2026-12-08 08:39:00	2026-12-09 11:08:51.316	Closed position profit (Demo)	DEMO_SEED	DEMO-621341371	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.318
cmxg0z9jr009hc49gqbv1ejxi	66	TX-20261209-PJE2PWF	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	59.6800	USD	POSTED	2026-12-08 06:52:00	2026-12-09 11:08:51.35	Closed position loss (Demo)	DEMO_SEED	DEMO-319827393	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.351
cmxg0z9ko009mc49gto7qzyfb	67	TX-20261209-0UYBKCT	cmxg0z7hk000ec49gw00ker8c	TRADING_PROFIT	TRADING_PROFIT	CREDIT	416.9600	USD	POSTED	2026-12-09 08:19:00	2026-12-09 11:08:51.382	Closed position profit (Demo)	DEMO_SEED	DEMO-697561883	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.384
cmxg0z9lk009rc49gxddke5cz	68	TX-20261209-IXONZFY	cmxg0z7hk000ec49gw00ker8c	TRADING_LOSS	TRADING_LOSS	DEBIT	67.3300	USD	POSTED	2026-12-09 06:28:00	2026-12-09 11:08:51.415	Closed position loss (Demo)	DEMO_SEED	DEMO-512556115	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.416
cmxg0z9mi009wc49g0963r7q3	69	TX-20261209-V0PX0NV	cmxg0z7hk000ec49gw00ker8c	FEE	FEE	DEBIT	15.0000	USD	POSTED	2026-11-19 11:08:48.661	2026-12-09 11:08:51.448	Monthly account fee (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.45
cmxg0z9nn00abc49gh8qyuen3	70	TX-20261209-ZQBXLAL	cmxg0z7hk000ec49gw00ker8c	BONUS	BONUS	CREDIT	100.0000	USD	POSTED	2026-10-30 11:08:48.661	2026-12-09 11:08:51.49	Loyalty bonus (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.492
cmxg0z9ql00bcc49gpffs800d	71	TX-20261209-V3MJHOJ	cmxg0z9q400bac49g7i1g0rbu	OPENING_BALANCE	OPENING_BALANCE	CREDIT	12000.0000	EUR	POSTED	2026-07-27 12:08:48.661	2026-12-09 11:08:51.595	Opening balance (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.597
cmxg0z9ro00bhc49gjncpypzu	72	TX-20261209-94BWY43	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	181.3500	EUR	POSTED	2026-08-02 08:13:00	2026-12-09 11:08:51.635	Closed position profit (Demo)	DEMO_SEED	DEMO-84844254	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.636
cmxg0z9sq00bmc49gbgdvdbe1	73	TX-20261209-LJA0XEM	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	68.2700	EUR	POSTED	2026-08-03 08:44:00	2026-12-09 11:08:51.673	Closed position loss (Demo)	DEMO_SEED	DEMO-207246450	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.674
cmxg0z9tq00brc49gchtl18oe	74	TX-20261209-RPVUJA9	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	68.5200	EUR	POSTED	2026-08-04 08:05:00	2026-12-09 11:08:51.709	Closed position profit (Demo)	DEMO_SEED	DEMO-527792891	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.71
cmxg0z9uz00bwc49g8ztz1yl0	75	TX-20261209-L9VNFGT	cmxg0z9q400bac49g7i1g0rbu	WITHDRAWAL	WITHDRAWAL	DEBIT	527.9500	EUR	POSTED	2026-08-04 12:02:00	2026-12-09 11:08:51.754	Withdrawal to bank account (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.755
cmxg0z9vy00c1c49g7x7jqr3a	76	TX-20261209-YUZTF1Y	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	67.3400	EUR	POSTED	2026-08-05 08:27:00	2026-12-09 11:08:51.789	Closed position profit (Demo)	DEMO_SEED	DEMO-445414207	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.79
cmxg0z9x300c6c49g40kf6k5p	77	TX-20261209-3F9PHKQ	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	79.8000	EUR	POSTED	2026-08-06 08:49:00	2026-12-09 11:08:51.83	Closed position loss (Demo)	DEMO_SEED	DEMO-239665236	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.831
cmxg0z9yi00cbc49g7ql0zvem	78	TX-20261209-DL7TYBP	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	58.9400	EUR	POSTED	2026-08-09 08:28:00	2026-12-09 11:08:51.881	Closed position loss (Demo)	DEMO_SEED	DEMO-491190132	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.882
cmxg0z9zq00cgc49gl7qcecuf	79	TX-20261209-VPOZ2HA	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	46.3600	EUR	POSTED	2026-08-11 08:48:00	2026-12-09 11:08:51.925	Closed position loss (Demo)	DEMO_SEED	DEMO-606825968	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.927
cmxg0za0w00clc49gb4n7dut9	80	TX-20261209-IAPVFHZ	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	46.9800	EUR	POSTED	2026-08-12 08:41:00	2026-12-09 11:08:51.967	Closed position profit (Demo)	DEMO_SEED	DEMO-139376679	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:51.968
cmxg0za1w00cqc49gmp1j5gb4	81	TX-20261209-JWBYLSX	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	72.4100	EUR	POSTED	2026-08-13 08:34:00	2026-12-09 11:08:52.003	Closed position profit (Demo)	DEMO_SEED	DEMO-756170183	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.004
cmxg0za2v00cvc49gcek44ygb	82	TX-20261209-VODF6RN	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	85.5800	EUR	POSTED	2026-08-16 08:02:00	2026-12-09 11:08:52.038	Closed position profit (Demo)	DEMO_SEED	DEMO-476851728	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.039
cmxg0za3v00d0c49gu5syxk3z	83	TX-20261209-NWZHEEX	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	25.8100	EUR	POSTED	2026-08-17 08:27:00	2026-12-09 11:08:52.073	Closed position profit (Demo)	DEMO_SEED	DEMO-1389397	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.075
cmxg0za4v00d5c49gwp0cpoxu	84	TX-20261209-MNOJZSR	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	190.4400	EUR	POSTED	2026-08-18 08:12:00	2026-12-09 11:08:52.11	Closed position profit (Demo)	DEMO_SEED	DEMO-620272750	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.111
cmxg0za5w00dac49gx2804ns7	85	TX-20261209-QI6NTIF	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	199.4200	EUR	POSTED	2026-08-19 08:44:00	2026-12-09 11:08:52.147	Closed position loss (Demo)	DEMO_SEED	DEMO-117508557	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.148
cmxg0za6v00dfc49gc0fw4v7s	86	TX-20261209-KNHRMXR	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	215.4800	EUR	POSTED	2026-08-20 08:08:00	2026-12-09 11:08:52.182	Closed position profit (Demo)	DEMO_SEED	DEMO-860886784	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.184
cmxg0za7w00dkc49gp4055p6x	87	TX-20261209-GQH8UJ0	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	160.0200	EUR	POSTED	2026-08-24 08:48:00	2026-12-09 11:08:52.218	Closed position loss (Demo)	DEMO_SEED	DEMO-840625723	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.22
cmxg0za8u00dpc49gu7crpnth	88	TX-20261209-LYQ0BV3	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	157.9800	EUR	POSTED	2026-08-25 08:41:00	2026-12-09 11:08:52.253	Closed position profit (Demo)	DEMO_SEED	DEMO-182102837	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.255
cmxg0zaa100duc49gmlym2sl1	89	TX-20261209-06TPLD0	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	194.7900	EUR	POSTED	2026-08-26 08:11:00	2026-12-09 11:08:52.296	Closed position profit (Demo)	DEMO_SEED	DEMO-234955032	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.297
cmxg0zab300dzc49ga137ryjf	90	TX-20261209-CKNML0T	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	38.7000	EUR	POSTED	2026-08-27 08:51:00	2026-12-09 11:08:52.334	Closed position loss (Demo)	DEMO_SEED	DEMO-18748160	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.336
cmxg0zac800e4c49g4k6oba0x	91	TX-20261209-BSICN7K	cmxg0z9q400bac49g7i1g0rbu	WITHDRAWAL	WITHDRAWAL	DEBIT	640.8300	EUR	POSTED	2026-08-27 12:00:00	2026-12-09 11:08:52.375	Withdrawal to bank account (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.377
cmxg0zad900e9c49gc8aiyheo	92	TX-20261209-DBTMAHK	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	102.0300	EUR	POSTED	2026-08-31 08:37:00	2026-12-09 11:08:52.411	Closed position loss (Demo)	DEMO_SEED	DEMO-228370753	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.413
cmxg0zaeb00eec49gsfmxiaj9	93	TX-20261209-OGHSYUO	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	17.2800	EUR	POSTED	2026-09-01 08:56:00	2026-12-09 11:08:52.45	Closed position loss (Demo)	DEMO_SEED	DEMO-505910131	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.451
cmxg0zafi00ejc49g9kbf1gun	94	TX-20261209-0GZEQ0N	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	212.3100	EUR	POSTED	2026-09-02 08:33:00	2026-12-09 11:08:52.492	Closed position profit (Demo)	DEMO_SEED	DEMO-528693503	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.494
cmxg0zagk00eoc49gs8ru4tc3	95	TX-20261209-GPUZIIN	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	215.2600	EUR	POSTED	2026-09-03 08:43:00	2026-12-09 11:08:52.531	Closed position profit (Demo)	DEMO_SEED	DEMO-84265301	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.532
cmxg0zahh00etc49gy5vv0oo9	96	TX-20261209-KPSKDBP	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	57.0400	EUR	POSTED	2026-09-06 08:07:00	2026-12-09 11:08:52.564	Closed position loss (Demo)	DEMO_SEED	DEMO-301124544	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.566
cmxg0zaig00eyc49gz5sguwo0	97	TX-20261209-CC2DPK0	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	30.8800	EUR	POSTED	2026-09-07 08:01:00	2026-12-09 11:08:52.599	Closed position profit (Demo)	DEMO_SEED	DEMO-991167071	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.601
cmxg0zajf00f3c49g8kyf5cc3	98	TX-20261209-2WAEDDH	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	17.2400	EUR	POSTED	2026-09-09 08:39:00	2026-12-09 11:08:52.634	Closed position loss (Demo)	DEMO_SEED	DEMO-38021814	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.635
cmxg0zake00f8c49gwvrludyk	99	TX-20261209-ZXURJTV	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	118.2900	EUR	POSTED	2026-09-10 08:49:00	2026-12-09 11:08:52.669	Closed position profit (Demo)	DEMO_SEED	DEMO-550229760	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.67
cmxg0zalc00fdc49gjgrokfgf	100	TX-20261209-XTWXXDL	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	98.3800	EUR	POSTED	2026-09-14 08:29:00	2026-12-09 11:08:52.703	Closed position loss (Demo)	DEMO_SEED	DEMO-230526783	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.704
cmxg0zamc00fic49gmvy00zgc	101	TX-20261209-EMB80MA	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	43.5400	EUR	POSTED	2026-09-16 08:14:00	2026-12-09 11:08:52.739	Closed position loss (Demo)	DEMO_SEED	DEMO-576552998	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.74
cmxg0zanb00fnc49g06gg727q	102	TX-20261209-J6SGC7U	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	84.8700	EUR	POSTED	2026-09-17 08:53:00	2026-12-09 11:08:52.774	Closed position profit (Demo)	DEMO_SEED	DEMO-909246501	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.775
cmxg0zao800fsc49gsz4y9zb2	103	TX-20261209-YUBMQ1C	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	29.6200	EUR	POSTED	2026-09-20 08:27:00	2026-12-09 11:08:52.807	Closed position profit (Demo)	DEMO_SEED	DEMO-157702907	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.809
cmxg0zap900fxc49gwkmretwc	104	TX-20261209-LRE2YDX	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	150.7300	EUR	POSTED	2026-09-21 08:56:00	2026-12-09 11:08:52.844	Closed position profit (Demo)	DEMO_SEED	DEMO-573562468	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.845
cmxg0zaq500g2c49gbb8tdvls	105	TX-20261209-WTCNTFV	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	41.3000	EUR	POSTED	2026-09-22 08:00:00	2026-12-09 11:08:52.876	Closed position profit (Demo)	DEMO_SEED	DEMO-134619167	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.877
cmxg0zar200g7c49gckltzatg	106	TX-20261209-AHTE36O	cmxg0z9q400bac49g7i1g0rbu	DEPOSIT	DEPOSIT	CREDIT	661.4000	EUR	POSTED	2026-09-22 10:44:00	2026-12-09 11:08:52.909	Bank transfer deposit (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.91
cmxg0zas500gcc49gl0j1rp0e	107	TX-20261209-TYUUODD	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	215.6600	EUR	POSTED	2026-09-23 08:30:00	2026-12-09 11:08:52.948	Closed position profit (Demo)	DEMO_SEED	DEMO-845161494	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.95
cmxg0zat900ghc49gqzy7m2on	108	TX-20261209-GFR2UMC	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	65.9000	EUR	POSTED	2026-09-27 08:20:00	2026-12-09 11:08:52.988	Closed position profit (Demo)	DEMO_SEED	DEMO-316192598	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:52.989
cmxg0zauh00gmc49g2pibqoug	109	TX-20261209-L9B40T0	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	102.9400	EUR	POSTED	2026-09-28 08:42:00	2026-12-09 11:08:53.032	Closed position loss (Demo)	DEMO_SEED	DEMO-441357024	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.033
cmxg0zavo00grc49g7mgnzrc5	110	TX-20261209-00DOQVW	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	55.5200	EUR	POSTED	2026-09-29 08:46:00	2026-12-09 11:08:53.075	Closed position profit (Demo)	DEMO_SEED	DEMO-128547516	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.076
cmxg0zawp00gwc49ggp1oj1wy	111	TX-20261209-8DSGGQH	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	30.0800	EUR	POSTED	2026-10-01 08:20:00	2026-12-09 11:08:53.112	Closed position loss (Demo)	DEMO_SEED	DEMO-763550246	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.114
cmxg0zaxr00h1c49gkbhp0y20	112	TX-20261209-N3HIU0W	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	47.8100	EUR	POSTED	2026-10-04 08:46:00	2026-12-09 11:08:53.151	Closed position loss (Demo)	DEMO_SEED	DEMO-680354808	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.152
cmxg0zayr00h6c49g767tivqs	113	TX-20261209-3KZRPWW	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	95.2500	EUR	POSTED	2026-10-05 08:55:00	2026-12-09 11:08:53.186	Closed position loss (Demo)	DEMO_SEED	DEMO-710669768	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.188
cmxg0zazt00hbc49g0vwden5a	114	TX-20261209-G0UBVOX	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	200.5200	EUR	POSTED	2026-10-06 08:14:00	2026-12-09 11:08:53.224	Closed position profit (Demo)	DEMO_SEED	DEMO-382565511	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.225
cmxg0zb0y00hgc49ggezornxp	115	TX-20261209-XQGHYM6	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	108.0400	EUR	POSTED	2026-10-07 08:56:00	2026-12-09 11:08:53.265	Closed position profit (Demo)	DEMO_SEED	DEMO-884499280	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.266
cmxg0zb2100hlc49g9x0txdct	116	TX-20261209-LI74MGR	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	102.1400	EUR	POSTED	2026-10-12 08:57:00	2026-12-09 11:08:53.303	Closed position profit (Demo)	DEMO_SEED	DEMO-578383007	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.305
cmxg0zb3600hqc49gdwt70hry	117	TX-20261209-RFX0DIZ	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	32.7100	EUR	POSTED	2026-10-14 08:30:00	2026-12-09 11:08:53.345	Closed position loss (Demo)	DEMO_SEED	DEMO-639935044	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.347
cmxg0zb4600hvc49gy8ioxh16	118	TX-20261209-PPGZPMH	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	124.3200	EUR	POSTED	2026-10-18 08:20:00	2026-12-09 11:08:53.381	Closed position loss (Demo)	DEMO_SEED	DEMO-595619627	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.382
cmxg0zb5500i0c49guw24kz47	119	TX-20261209-SMR03PP	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	172.8800	EUR	POSTED	2026-10-20 08:13:00	2026-12-09 11:08:53.416	Closed position loss (Demo)	DEMO_SEED	DEMO-491678671	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.417
cmxg0zb6200i5c49gortkpytu	120	TX-20261209-5GSP0TF	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	21.8400	EUR	POSTED	2026-10-21 08:09:00	2026-12-09 11:08:53.449	Closed position loss (Demo)	DEMO_SEED	DEMO-931741154	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.45
cmxg0zb7300iac49gtye0qdwj	121	TX-20261209-0SGLELU	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	70.5100	EUR	POSTED	2026-10-22 08:08:00	2026-12-09 11:08:53.486	Closed position loss (Demo)	DEMO_SEED	DEMO-190217319	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.487
cmxg0zb8600ifc49gx29nxp9p	122	TX-20261209-5SRW5MW	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	34.5800	EUR	POSTED	2026-10-25 08:25:00	2026-12-09 11:08:53.525	Closed position profit (Demo)	DEMO_SEED	DEMO-350769690	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.526
cmxg0zb9900ikc49gthzvx8v0	123	TX-20261209-VKJZPEJ	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	66.1900	EUR	POSTED	2026-10-26 08:08:00	2026-12-09 11:08:53.564	Closed position profit (Demo)	DEMO_SEED	DEMO-92644524	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.566
cmxg0zbah00ipc49gemjc41qu	124	TX-20261209-PCSNK8F	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	52.0400	EUR	POSTED	2026-10-27 08:00:00	2026-12-09 11:08:53.608	Closed position profit (Demo)	DEMO_SEED	DEMO-454407992	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.609
cmxg0zbbn00iuc49gmiiozhek	125	TX-20261209-HL44QO0	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	120.7700	EUR	POSTED	2026-10-28 08:43:00	2026-12-09 11:08:53.65	Closed position profit (Demo)	DEMO_SEED	DEMO-870872083	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.651
cmxg0zbcp00izc49gz7fk1p1m	126	TX-20261209-XXAZTXO	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	122.9200	EUR	POSTED	2026-11-01 08:07:00	2026-12-09 11:08:53.688	Closed position loss (Demo)	DEMO_SEED	DEMO-234724591	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.689
cmxg0zbdu00j4c49g5xqsfayr	127	TX-20261209-XFQMYVQ	cmxg0z9q400bac49g7i1g0rbu	DEPOSIT	DEPOSIT	CREDIT	2131.9500	EUR	POSTED	2026-11-01 10:47:00	2026-12-09 11:08:53.729	Bank transfer deposit (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.731
cmxg0zbew00j9c49gs8c5nyzy	128	TX-20261209-YUXHJ7T	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	136.6000	EUR	POSTED	2026-11-04 08:30:00	2026-12-09 11:08:53.767	Closed position loss (Demo)	DEMO_SEED	DEMO-243226624	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.768
cmxg0zbfw00jec49gyj00cl1x	129	TX-20261209-7TADEWS	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	32.8700	EUR	POSTED	2026-11-05 08:44:00	2026-12-09 11:08:53.803	Closed position profit (Demo)	DEMO_SEED	DEMO-436658127	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.805
cmxg0zbgw00jjc49gh6o063j8	130	TX-20261209-KC0AEKG	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	99.4100	EUR	POSTED	2026-11-08 08:33:00	2026-12-09 11:08:53.839	Closed position loss (Demo)	DEMO_SEED	DEMO-991926676	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.84
cmxg0zbhz00joc49gpzngfnff	131	TX-20261209-KM5SIOK	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	19.9500	EUR	POSTED	2026-11-09 08:09:00	2026-12-09 11:08:53.879	Closed position loss (Demo)	DEMO_SEED	DEMO-561129867	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.88
cmxg0zbj000jtc49gbsgwrg6r	132	TX-20261209-VRN2FZA	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	24.2400	EUR	POSTED	2026-11-10 08:07:00	2026-12-09 11:08:53.915	Closed position loss (Demo)	DEMO_SEED	DEMO-725170320	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.916
cmxg0zbjw00jyc49g2ptfadlo	133	TX-20261209-DB1HNNJ	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	73.0000	EUR	POSTED	2026-11-12 08:43:00	2026-12-09 11:08:53.947	Closed position profit (Demo)	DEMO_SEED	DEMO-64412022	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.949
cmxg0zbkw00k3c49g7wttld0q	134	TX-20261209-60DA0XX	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	31.6900	EUR	POSTED	2026-11-15 08:38:00	2026-12-09 11:08:53.983	Closed position profit (Demo)	DEMO_SEED	DEMO-180509888	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:53.984
cmxg0zblz00k8c49gqflbfhci	135	TX-20261209-GRMW1K0	cmxg0z9q400bac49g7i1g0rbu	WITHDRAWAL	WITHDRAWAL	DEBIT	741.2600	EUR	POSTED	2026-11-15 12:27:00	2026-12-09 11:08:54.022	Withdrawal to bank account (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.023
cmxg0zbn200kdc49g94knw5rg	136	TX-20261209-WPO05P0	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	21.0100	EUR	POSTED	2026-11-17 08:46:00	2026-12-09 11:08:54.061	Closed position profit (Demo)	DEMO_SEED	DEMO-621440105	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.062
cmxg0zbnz00kic49ggzihrh1r	137	TX-20261209-HKNRKGO	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	49.3500	EUR	POSTED	2026-11-19 08:21:00	2026-12-09 11:08:54.094	Closed position loss (Demo)	DEMO_SEED	DEMO-78897319	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.095
cmxg0zbox00knc49g4ord9gqy	138	TX-20261209-3GMPD4S	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	188.4200	EUR	POSTED	2026-11-22 08:29:00	2026-12-09 11:08:54.128	Closed position loss (Demo)	DEMO_SEED	DEMO-135397417	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.129
cmxg0zbpu00ksc49g1p5cll1e	139	TX-20261209-DPPETTH	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	77.2700	EUR	POSTED	2026-11-23 08:06:00	2026-12-09 11:08:54.162	Closed position profit (Demo)	DEMO_SEED	DEMO-69420442	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.163
cmxg0zbqt00kxc49gq2uf1u0w	140	TX-20261209-OCFPGMN	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	140.5900	EUR	POSTED	2026-11-24 08:02:00	2026-12-09 11:08:54.197	Closed position profit (Demo)	DEMO_SEED	DEMO-179484900	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.198
cmxg0zbrr00l2c49gsgc4ylj1	141	TX-20261209-QAYRGFV	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	56.5000	EUR	POSTED	2026-11-25 08:24:00	2026-12-09 11:08:54.23	Closed position profit (Demo)	DEMO_SEED	DEMO-696230333	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.231
cmxg0zbsp00l7c49gugrt6z5n	142	TX-20261209-1YMEXTR	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	64.2400	EUR	POSTED	2026-11-26 08:46:00	2026-12-09 11:08:54.264	Closed position loss (Demo)	DEMO_SEED	DEMO-76795526	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.266
cmxg0zbtl00lcc49gva60m5hu	143	TX-20261209-LIXNGBV	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	89.0200	EUR	POSTED	2026-11-29 08:11:00	2026-12-09 11:08:54.297	Closed position loss (Demo)	DEMO_SEED	DEMO-218060690	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.298
cmxg0zbup00lhc49g3vcm1f1d	144	TX-20261209-EOXY07E	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	124.7600	EUR	POSTED	2026-12-01 08:06:00	2026-12-09 11:08:54.336	Closed position loss (Demo)	DEMO_SEED	DEMO-929544321	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.337
cmxg0zbvn00lmc49ga1ynvpc3	145	TX-20261209-BUNNTMU	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	126.2600	EUR	POSTED	2026-12-03 08:53:00	2026-12-09 11:08:54.37	Closed position profit (Demo)	DEMO_SEED	DEMO-664064815	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.371
cmxg0zbwk00lrc49gx0197xvo	146	TX-20261209-HWTMNCC	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	183.0600	EUR	POSTED	2026-12-06 08:25:00	2026-12-09 11:08:54.403	Closed position profit (Demo)	DEMO_SEED	DEMO-812826062	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.404
cmxg0zbxk00lwc49gixgbwmwy	147	TX-20261209-YHJJSOK	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	143.9300	EUR	POSTED	2026-12-07 08:14:00	2026-12-09 11:08:54.44	Closed position profit (Demo)	DEMO_SEED	DEMO-387033724	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.441
cmxg0zbyi00m1c49gihuezr8s	148	TX-20261209-YQ0BUO7	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	64.3400	EUR	POSTED	2026-12-08 08:32:00	2026-12-09 11:08:54.473	Closed position profit (Demo)	DEMO_SEED	DEMO-793441013	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.474
cmxg0zbzf00m6c49gdt0tx4ms	149	TX-20261209-EEH0LES	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	17.3400	EUR	POSTED	2026-12-08 06:08:00	2026-12-09 11:08:54.507	Closed position loss (Demo)	DEMO_SEED	DEMO-969551665	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.508
cmxg0zc0g00mbc49geu65pkow	150	TX-20261209-PJNWQUQ	cmxg0z9q400bac49g7i1g0rbu	TRADING_PROFIT	TRADING_PROFIT	CREDIT	145.4400	EUR	POSTED	2026-12-09 08:21:00	2026-12-09 11:08:54.543	Closed position profit (Demo)	DEMO_SEED	DEMO-474241248	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.544
cmxg0zc1c00mgc49gk2ni3srr	151	TX-20261209-ZYXQFGG	cmxg0z9q400bac49g7i1g0rbu	TRADING_LOSS	TRADING_LOSS	DEBIT	45.2400	EUR	POSTED	2026-12-09 06:58:00	2026-12-09 11:08:54.575	Closed position loss (Demo)	DEMO_SEED	DEMO-858471785	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.576
cmxg0zc2c00mlc49gwif7v11q	152	TX-20261209-XCUJ9CK	cmxg0z9q400bac49g7i1g0rbu	FEE	FEE	DEBIT	15.0000	EUR	POSTED	2026-11-19 11:08:48.661	2026-12-09 11:08:54.611	Monthly account fee (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.613
cmxg0zc3f00n2c49grmsrna5i	153	TX-20261209-RIOX7AH	cmxg0z9q400bac49g7i1g0rbu	BONUS	BONUS	CREDIT	100.0000	EUR	POSTED	2026-10-30 11:08:48.661	2026-12-09 11:08:54.65	Loyalty bonus (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.651
cmxg0zc5q00o4c49go79zpecn	154	TX-20261209-Z571PTW	cmxg0zc5c00o2c49gsahjcc90	OPENING_BALANCE	OPENING_BALANCE	CREDIT	48000.0000	USD	POSTED	2026-07-12 12:08:48.661	2026-12-09 11:08:54.733	Opening balance (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.734
cmxg0zc6l00o9c49gu06nq7lo	155	TX-20261209-FJPYKKU	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	402.2200	USD	POSTED	2026-07-13 08:25:00	2026-12-09 11:08:54.764	Closed position loss (Demo)	DEMO_SEED	DEMO-280406612	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.765
cmxg0zc7e00oec49g7jotx4dt	156	TX-20261209-N0IFHKF	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	691.2700	USD	POSTED	2026-07-16 08:27:00	2026-12-09 11:08:54.793	Closed position loss (Demo)	DEMO_SEED	DEMO-867892433	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.794
cmxg0zc8d00ojc49gg6p9g3u6	157	TX-20261209-UPWJFG1	cmxg0zc5c00o2c49gsahjcc90	WITHDRAWAL	WITHDRAWAL	DEBIT	1073.6500	USD	POSTED	2026-07-16 12:05:00	2026-12-09 11:08:54.828	Withdrawal to bank account (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.829
cmxg0zc9300ooc49g5vz6ogkx	158	TX-20261209-PZKFUZN	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	853.3100	USD	POSTED	2026-07-20 08:49:00	2026-12-09 11:08:54.854	Closed position loss (Demo)	DEMO_SEED	DEMO-45954094	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.856
cmxg0zc9w00otc49gyins43ty	159	TX-20261209-G9J1KE8	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	635.7400	USD	POSTED	2026-07-22 08:31:00	2026-12-09 11:08:54.883	Closed position profit (Demo)	DEMO_SEED	DEMO-305999637	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.884
cmxg0zcap00oyc49gal384vme	160	TX-20261209-YAROCAX	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	805.6700	USD	POSTED	2026-07-23 08:27:00	2026-12-09 11:08:54.912	Closed position profit (Demo)	DEMO_SEED	DEMO-673161716	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.913
cmxg0zcbl00p3c49ghz07hbnv	161	TX-20261209-QCBZYB9	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	205.9800	USD	POSTED	2026-07-26 08:38:00	2026-12-09 11:08:54.944	Closed position profit (Demo)	DEMO_SEED	DEMO-54715896	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.945
cmxg0zccr00p8c49g0h3240ai	162	TX-20261209-B5XKPCM	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	208.4000	USD	POSTED	2026-07-28 08:22:00	2026-12-09 11:08:54.986	Closed position profit (Demo)	DEMO_SEED	DEMO-305935296	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:54.987
cmxg0zcdy00pdc49g3tykqaq3	163	TX-20261209-CZ2ULLG	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	496.5300	USD	POSTED	2026-07-29 08:21:00	2026-12-09 11:08:55.029	Closed position profit (Demo)	DEMO_SEED	DEMO-259994943	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.03
cmxg0zcew00pic49gho0anx4p	164	TX-20261209-PGSB0GA	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	616.3300	USD	POSTED	2026-07-30 08:16:00	2026-12-09 11:08:55.063	Closed position loss (Demo)	DEMO_SEED	DEMO-877430604	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.064
cmxg0zcfv00pnc49gkzheqx8t	165	TX-20261209-Q38SBOI	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	337.7300	USD	POSTED	2026-08-02 08:51:00	2026-12-09 11:08:55.099	Closed position loss (Demo)	DEMO_SEED	DEMO-208542145	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.1
cmxg0zcgx00psc49gnt8lpxmt	166	TX-20261209-HT0ZPIW	cmxg0zc5c00o2c49gsahjcc90	WITHDRAWAL	WITHDRAWAL	DEBIT	1356.8800	USD	POSTED	2026-08-02 12:04:00	2026-12-09 11:08:55.137	Withdrawal to bank account (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.138
cmxg0zchn00pxc49gp0qsaiw5	167	TX-20261209-MFW1AS4	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	320.7500	USD	POSTED	2026-08-03 08:20:00	2026-12-09 11:08:55.163	Closed position loss (Demo)	DEMO_SEED	DEMO-868808438	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.164
cmxg0zcih00q2c49gu38koq6m	168	TX-20261209-ACZNFEM	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	520.1200	USD	POSTED	2026-08-04 08:19:00	2026-12-09 11:08:55.193	Closed position loss (Demo)	DEMO_SEED	DEMO-427660555	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.194
cmxg0zcj900q7c49gx5mwcgp2	169	TX-20261209-Q8BTX03	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	821.4900	USD	POSTED	2026-08-10 08:11:00	2026-12-09 11:08:55.22	Closed position profit (Demo)	DEMO_SEED	DEMO-270712532	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.221
cmxg0zcjz00qcc49gyrkwojlz	170	TX-20261209-6GLCH6A	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	282.2200	USD	POSTED	2026-08-12 08:05:00	2026-12-09 11:08:55.247	Closed position loss (Demo)	DEMO_SEED	DEMO-205994459	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.248
cmxg0zckt00qhc49gv3wpb5m0	171	TX-20261209-FMVCQCC	cmxg0zc5c00o2c49gsahjcc90	DEPOSIT	DEPOSIT	CREDIT	4088.4600	USD	POSTED	2026-08-12 10:47:00	2026-12-09 11:08:55.276	Bank transfer deposit (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.277
cmxg0zclm00qmc49gw0hy0ida	172	TX-20261209-0XXR92J	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	418.8100	USD	POSTED	2026-08-18 08:58:00	2026-12-09 11:08:55.305	Closed position loss (Demo)	DEMO_SEED	DEMO-831760417	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.306
cmxg0zcml00qrc49g2iy2z3j4	173	TX-20261209-QST8JUK	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	724.4500	USD	POSTED	2026-08-19 08:14:00	2026-12-09 11:08:55.34	Closed position profit (Demo)	DEMO_SEED	DEMO-330630059	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.341
cmxg0zcne00qwc49gzus6820x	174	TX-20261209-5WDMJED	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	168.4500	USD	POSTED	2026-08-23 08:35:00	2026-12-09 11:08:55.369	Closed position profit (Demo)	DEMO_SEED	DEMO-110910890	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.37
cmxg0zco900r1c49gndxi57n6	175	TX-20261209-IHPWZID	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	644.7600	USD	POSTED	2026-08-24 08:45:00	2026-12-09 11:08:55.4	Closed position profit (Demo)	DEMO_SEED	DEMO-623067260	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.401
cmxg0zcp100r6c49g94qbfu65	176	TX-20261209-DWSNDKS	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	826.2100	USD	POSTED	2026-08-25 08:17:00	2026-12-09 11:08:55.428	Closed position loss (Demo)	DEMO_SEED	DEMO-659166876	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.429
cmxg0zcpr00rbc49g947hgfq3	177	TX-20261209-JRPFIKY	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	244.0800	USD	POSTED	2026-08-26 08:18:00	2026-12-09 11:08:55.455	Closed position profit (Demo)	DEMO_SEED	DEMO-715287224	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.456
cmxg0zcqk00rgc49gs3i0n9bs	178	TX-20261209-I0EF7XR	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	776.8000	USD	POSTED	2026-08-27 08:49:00	2026-12-09 11:08:55.483	Closed position profit (Demo)	DEMO_SEED	DEMO-505803316	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.484
cmxg0zcre00rlc49g1e8qp5af	179	TX-20261209-INDB3WS	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	366.7700	USD	POSTED	2026-08-30 08:56:00	2026-12-09 11:08:55.513	Closed position profit (Demo)	DEMO_SEED	DEMO-254851690	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.514
cmxg0zcs800rqc49gkxpjxurj	180	TX-20261209-DOXX4MD	cmxg0zc5c00o2c49gsahjcc90	COMMISSION	COMMISSION	DEBIT	8.0800	USD	POSTED	2026-09-03 07:18:00	2026-12-09 11:08:55.544	Trading commission (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.545
cmxg0zct300rvc49gpg72ofuk	181	TX-20261209-U0RJTZ0	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	68.5900	USD	POSTED	2026-09-06 08:06:00	2026-12-09 11:08:55.574	Closed position profit (Demo)	DEMO_SEED	DEMO-933216179	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.575
cmxg0zctt00s0c49ghex2gxfi	182	TX-20261209-JO6LW03	cmxg0zc5c00o2c49gsahjcc90	DEPOSIT	DEPOSIT	CREDIT	6275.3900	USD	POSTED	2026-09-06 10:09:00	2026-12-09 11:08:55.6	Bank transfer deposit (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.601
cmxg0zcul00s5c49g2lk21kon	183	TX-20261209-NZUERYM	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	147.4200	USD	POSTED	2026-09-07 08:29:00	2026-12-09 11:08:55.628	Closed position loss (Demo)	DEMO_SEED	DEMO-660133616	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.629
cmxg0zcvd00sac49gxh6vgslk	184	TX-20261209-YDFKFQM	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	264.5100	USD	POSTED	2026-09-08 08:30:00	2026-12-09 11:08:55.656	Closed position profit (Demo)	DEMO_SEED	DEMO-71120821	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.657
cmxg0zcwh00sfc49g68py8z5f	185	TX-20261209-7IROBIO	cmxg0zc5c00o2c49gsahjcc90	COMMISSION	COMMISSION	DEBIT	12.8700	USD	POSTED	2026-09-08 07:01:00	2026-12-09 11:08:55.697	Trading commission (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.698
cmxg0zcxd00skc49g6ome2e1h	186	TX-20261209-BWEC7QG	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	74.6600	USD	POSTED	2026-09-13 08:09:00	2026-12-09 11:08:55.729	Closed position profit (Demo)	DEMO_SEED	DEMO-935061668	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.73
cmxg0zcyd00spc49gqls34k4u	187	TX-20261209-VZQO50O	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	298.9200	USD	POSTED	2026-09-14 08:17:00	2026-12-09 11:08:55.765	Closed position loss (Demo)	DEMO_SEED	DEMO-779240793	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.766
cmxg0zcz400suc49ghvzs846u	188	TX-20261209-TPEHIPF	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	512.9000	USD	POSTED	2026-09-16 08:13:00	2026-12-09 11:08:55.791	Closed position profit (Demo)	DEMO_SEED	DEMO-134086823	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.792
cmxg0zczx00szc49g8onh2ejt	189	TX-20261209-U4YACMZ	cmxg0zc5c00o2c49gsahjcc90	WITHDRAWAL	WITHDRAWAL	DEBIT	3622.4700	USD	POSTED	2026-09-16 12:03:00	2026-12-09 11:08:55.82	Withdrawal to bank account (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.821
cmxg0zd0r00t4c49gw2dal9q5	190	TX-20261209-06PTYKF	cmxg0zc5c00o2c49gsahjcc90	COMMISSION	COMMISSION	DEBIT	19.2600	USD	POSTED	2026-09-16 07:15:00	2026-12-09 11:08:55.85	Trading commission (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.851
cmxg0zd1i00t9c49gkdlsxi3r	191	TX-20261209-CXAYEMV	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	536.2800	USD	POSTED	2026-09-17 08:01:00	2026-12-09 11:08:55.877	Closed position profit (Demo)	DEMO_SEED	DEMO-403524157	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.878
cmxg0zd2d00tec49go8xnupo2	192	TX-20261209-N088NHB	cmxg0zc5c00o2c49gsahjcc90	WITHDRAWAL	WITHDRAWAL	DEBIT	2713.4300	USD	POSTED	2026-09-17 12:05:00	2026-12-09 11:08:55.909	Withdrawal to bank account (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.909
cmxg0zd3700tjc49gvlcxn93f	193	TX-20261209-D6JKAOG	cmxg0zc5c00o2c49gsahjcc90	COMMISSION	COMMISSION	DEBIT	14.4400	USD	POSTED	2026-09-17 07:41:00	2026-12-09 11:08:55.938	Trading commission (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.939
cmxg0zd4000toc49gt9q0in7z	194	TX-20261209-X4X2OGE	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	764.3400	USD	POSTED	2026-09-20 08:37:00	2026-12-09 11:08:55.967	Closed position profit (Demo)	DEMO_SEED	DEMO-454603873	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.968
cmxg0zd4s00ttc49gjdzeic3r	195	TX-20261209-JXR0TJ5	cmxg0zc5c00o2c49gsahjcc90	DEPOSIT	DEPOSIT	CREDIT	3080.5500	USD	POSTED	2026-09-21 10:01:00	2026-12-09 11:08:55.995	Bank transfer deposit (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:55.996
cmxg0zd5o00tyc49g63e3xpbh	196	TX-20261209-4M2IGBY	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	508.3000	USD	POSTED	2026-09-22 08:26:00	2026-12-09 11:08:56.028	Closed position loss (Demo)	DEMO_SEED	DEMO-658128984	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.029
cmxg0zd6h00u3c49g1y1zx0e1	197	TX-20261209-D0WYCXZ	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	137.4100	USD	POSTED	2026-09-23 08:17:00	2026-12-09 11:08:56.056	Closed position profit (Demo)	DEMO_SEED	DEMO-286745793	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.057
cmxg0zd7a00u8c49ggmebfx8q	198	TX-20261209-MVAA0E0	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	856.1200	USD	POSTED	2026-09-27 08:00:00	2026-12-09 11:08:56.086	Closed position profit (Demo)	DEMO_SEED	DEMO-202184472	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.087
cmxg0zd8100udc49gz38erlbz	199	TX-20261209-CFGXJCW	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	460.6000	USD	POSTED	2026-09-28 08:01:00	2026-12-09 11:08:56.113	Closed position profit (Demo)	DEMO_SEED	DEMO-51158105	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.114
cmxg0zd8s00uic49gw7fb2hv3	200	TX-20261209-MAKKSDE	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	653.3600	USD	POSTED	2026-09-30 08:56:00	2026-12-09 11:08:56.14	Closed position profit (Demo)	DEMO_SEED	DEMO-735033311	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.141
cmxg0zd9k00unc49gkt8bv3nq	201	TX-20261209-DA3LGP7	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	637.2100	USD	POSTED	2026-10-01 08:01:00	2026-12-09 11:08:56.168	Closed position profit (Demo)	DEMO_SEED	DEMO-988666044	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.169
cmxg0zdae00usc49gvoxidm7l	202	TX-20261209-NYSZTBS	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	531.8600	USD	POSTED	2026-10-04 08:39:00	2026-12-09 11:08:56.198	Closed position profit (Demo)	DEMO_SEED	DEMO-816622119	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.198
cmxg0zdb800uxc49gxkndvuj7	203	TX-20261209-T4VKSYT	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	289.8400	USD	POSTED	2026-10-07 08:52:00	2026-12-09 11:08:56.227	Closed position profit (Demo)	DEMO_SEED	DEMO-3086063	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.228
cmxg0zdcb00v2c49gzr83qizz	204	TX-20261209-AUYL7V8	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	784.7500	USD	POSTED	2026-10-08 08:01:00	2026-12-09 11:08:56.266	Closed position profit (Demo)	DEMO_SEED	DEMO-706448173	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.268
cmxg0zddr00v7c49gin2umbhb	205	TX-20261209-90SLF6B	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	423.2300	USD	POSTED	2026-10-11 08:15:00	2026-12-09 11:08:56.318	Closed position profit (Demo)	DEMO_SEED	DEMO-604391024	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.319
cmxg0zdf400vcc49glq02cub7	206	TX-20261209-KWQKME4	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	765.4700	USD	POSTED	2026-10-12 08:22:00	2026-12-09 11:08:56.367	Closed position profit (Demo)	DEMO_SEED	DEMO-777859272	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.368
cmxg0zdge00vhc49gkcrunu0w	207	TX-20261209-BAZV2HT	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	465.3800	USD	POSTED	2026-10-13 08:23:00	2026-12-09 11:08:56.412	Closed position profit (Demo)	DEMO_SEED	DEMO-344160201	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.414
cmxg0zdhh00vmc49g176j9a1e	208	TX-20261209-TMGRA03	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	771.0000	USD	POSTED	2026-10-14 08:50:00	2026-12-09 11:08:56.452	Closed position loss (Demo)	DEMO_SEED	DEMO-569041197	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.453
cmxg0zdif00vrc49gpatvqcer	209	TX-20261209-A0KOLTH	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	343.8900	USD	POSTED	2026-10-15 08:23:00	2026-12-09 11:08:56.486	Closed position loss (Demo)	DEMO_SEED	DEMO-702320249	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.487
cmxg0zdjk00vwc49g8p1o084q	210	TX-20261209-RUKDYGH	cmxg0zc5c00o2c49gsahjcc90	DEPOSIT	DEPOSIT	CREDIT	4807.0700	USD	POSTED	2026-10-15 10:28:00	2026-12-09 11:08:56.528	Bank transfer deposit (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.528
cmxg0zdkh00w1c49gvdrffdch	211	TX-20261209-RFXY0GL	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	300.6000	USD	POSTED	2026-10-18 08:12:00	2026-12-09 11:08:56.561	Closed position loss (Demo)	DEMO_SEED	DEMO-48147489	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.562
cmxg0zdlc00w6c49gth306aox	212	TX-20261209-0CGJSCT	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	292.4100	USD	POSTED	2026-10-19 08:46:00	2026-12-09 11:08:56.591	Closed position profit (Demo)	DEMO_SEED	DEMO-333773058	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.592
cmxg0zdm500wbc49gez59sim3	213	TX-20261209-IZD0S6L	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	237.0800	USD	POSTED	2026-10-20 08:18:00	2026-12-09 11:08:56.621	Closed position profit (Demo)	DEMO_SEED	DEMO-35091584	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.622
cmxg0zdn200wgc49g8fd2j7dl	214	TX-20261209-AJZ4JLB	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	628.6300	USD	POSTED	2026-10-21 08:19:00	2026-12-09 11:08:56.653	Closed position loss (Demo)	DEMO_SEED	DEMO-132003613	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.654
cmxg0zdo500wlc49g36blm6p4	215	TX-20261209-TUHGTPJ	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	677.8400	USD	POSTED	2026-10-22 08:07:00	2026-12-09 11:08:56.692	Closed position loss (Demo)	DEMO_SEED	DEMO-176835136	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.693
cmxg0zdp700wqc49go6k6jsd9	216	TX-20261209-ONZ4JOC	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	109.6600	USD	POSTED	2026-10-25 08:33:00	2026-12-09 11:08:56.73	Closed position loss (Demo)	DEMO_SEED	DEMO-503397725	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.731
cmxg0zdqe00wvc49g305du71o	217	TX-20261209-YQBS2QT	cmxg0zc5c00o2c49gsahjcc90	DEPOSIT	DEPOSIT	CREDIT	7614.4900	USD	POSTED	2026-10-25 10:41:00	2026-12-09 11:08:56.773	Bank transfer deposit (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.774
cmxg0zdrc00x0c49g2u0e7oma	218	TX-20261209-RQQTWZF	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	619.4300	USD	POSTED	2026-10-26 08:03:00	2026-12-09 11:08:56.808	Closed position profit (Demo)	DEMO_SEED	DEMO-855266705	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.809
cmxg0zds400x5c49ge01yh2js	219	TX-20261209-M3PZCBV	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	149.7500	USD	POSTED	2026-10-27 08:01:00	2026-12-09 11:08:56.836	Closed position loss (Demo)	DEMO_SEED	DEMO-166538825	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.836
cmxg0zdt000xac49gyu4wc3j9	220	TX-20261209-WMRD4MU	cmxg0zc5c00o2c49gsahjcc90	WITHDRAWAL	WITHDRAWAL	DEBIT	3129.7000	USD	POSTED	2026-10-27 12:44:00	2026-12-09 11:08:56.868	Withdrawal to bank account (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.869
cmxg0zdtx00xfc49g85rcpk30	221	TX-20261209-WSBGXFF	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	613.1900	USD	POSTED	2026-10-29 08:21:00	2026-12-09 11:08:56.901	Closed position profit (Demo)	DEMO_SEED	DEMO-131806988	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.902
cmxg0zduv00xkc49gw5x9l5yj	222	TX-20261209-AKPQLS7	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	130.0200	USD	POSTED	2026-11-01 08:18:00	2026-12-09 11:08:56.934	Closed position profit (Demo)	DEMO_SEED	DEMO-894683670	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.935
cmxg0zdvz00xpc49gcx6swech	223	TX-20261209-KK2E4XJ	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	440.4600	USD	POSTED	2026-11-02 08:08:00	2026-12-09 11:08:56.975	Closed position loss (Demo)	DEMO_SEED	DEMO-213305639	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:56.976
cmxg0zdx600xuc49gbxn88tlu	224	TX-20261209-VGOM8KK	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	539.7700	USD	POSTED	2026-11-03 08:22:00	2026-12-09 11:08:57.018	Closed position profit (Demo)	DEMO_SEED	DEMO-436095634	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.019
cmxg0zdy500xzc49gbpg5f46k	225	TX-20261209-EXWRB73	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	734.7800	USD	POSTED	2026-11-05 08:14:00	2026-12-09 11:08:57.052	Closed position loss (Demo)	DEMO_SEED	DEMO-84603047	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.053
cmxg0zdyz00y4c49gvsuck82j	226	TX-20261209-QXJPBZQ	cmxg0zc5c00o2c49gsahjcc90	DEPOSIT	DEPOSIT	CREDIT	2128.0800	USD	POSTED	2026-11-05 10:54:00	2026-12-09 11:08:57.083	Bank transfer deposit (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.084
cmxg0zdzw00y9c49gvsgmgih7	227	TX-20261209-RE5X9RY	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	180.8800	USD	POSTED	2026-11-08 08:36:00	2026-12-09 11:08:57.115	Closed position loss (Demo)	DEMO_SEED	DEMO-19259521	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.116
cmxg0ze1100yec49g7ecco2lv	228	TX-20261209-DKF4UNY	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	233.3600	USD	POSTED	2026-11-10 08:36:00	2026-12-09 11:08:57.157	Closed position loss (Demo)	DEMO_SEED	DEMO-272596202	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.157
cmxg0ze2700yjc49g89keukgc	229	TX-20261209-Q9WGPIK	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	669.9000	USD	POSTED	2026-11-11 08:40:00	2026-12-09 11:08:57.198	Closed position profit (Demo)	DEMO_SEED	DEMO-688080318	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.199
cmxg0ze3500yoc49golq4jns5	230	TX-20261209-FGIYRZS	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	839.1500	USD	POSTED	2026-11-12 08:23:00	2026-12-09 11:08:57.232	Closed position profit (Demo)	DEMO_SEED	DEMO-97991302	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.233
cmxg0ze3z00ytc49gf4lij2d2	231	TX-20261209-ECHZFHC	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	124.4900	USD	POSTED	2026-11-15 08:48:00	2026-12-09 11:08:57.262	Closed position profit (Demo)	DEMO_SEED	DEMO-297280624	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.263
cmxg0ze4v00yyc49gsx8v55h4	232	TX-20261209-FKCIDJF	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	216.1100	USD	POSTED	2026-11-17 08:32:00	2026-12-09 11:08:57.295	Closed position loss (Demo)	DEMO_SEED	DEMO-243843290	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.295
cmxg0ze5t00z3c49gol86yxdi	233	TX-20261209-RP0PJEZ	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	645.3400	USD	POSTED	2026-11-19 08:53:00	2026-12-09 11:08:57.329	Closed position profit (Demo)	DEMO_SEED	DEMO-434842429	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.33
cmxg0ze6t00z8c49g87cs89rg	234	TX-20261209-FZMFQ4N	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	209.5700	USD	POSTED	2026-11-22 08:51:00	2026-12-09 11:08:57.364	Closed position profit (Demo)	DEMO_SEED	DEMO-735020033	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.365
cmxg0ze7w00zdc49gm1baa6n4	235	TX-20261209-D02UDDX	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	232.8000	USD	POSTED	2026-11-24 08:14:00	2026-12-09 11:08:57.403	Closed position profit (Demo)	DEMO_SEED	DEMO-641997136	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.404
cmxg0ze8x00zic49gfh8jie4q	236	TX-20261209-JMYVDJQ	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	562.9500	USD	POSTED	2026-11-25 08:40:00	2026-12-09 11:08:57.441	Closed position profit (Demo)	DEMO_SEED	DEMO-495105874	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.442
cmxg0ze9t00znc49gqroy2i2t	237	TX-20261209-T0WUXM6	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	684.9400	USD	POSTED	2026-11-29 08:18:00	2026-12-09 11:08:57.472	Closed position loss (Demo)	DEMO_SEED	DEMO-228517848	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.473
cmxg0zear00zsc49g3pfotwbv	238	TX-20261209-ML0CJZB	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	188.2900	USD	POSTED	2026-12-01 08:39:00	2026-12-09 11:08:57.507	Closed position loss (Demo)	DEMO_SEED	DEMO-863152035	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.507
cmxg0zebo00zxc49ggeb2ujz9	239	TX-20261209-C6ZIW2M	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	684.8100	USD	POSTED	2026-12-02 08:12:00	2026-12-09 11:08:57.54	Closed position loss (Demo)	DEMO_SEED	DEMO-907764896	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.54
cmxg0zech0102c49gwqg1mp7d	240	TX-20261209-LEHAPAA	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	96.2600	USD	POSTED	2026-12-03 08:38:00	2026-12-09 11:08:57.569	Closed position loss (Demo)	DEMO_SEED	DEMO-486786394	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.569
cmxg0zedb0107c49gzlypg0cw	241	TX-20261209-FFL6Y2N	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	701.1700	USD	POSTED	2026-12-07 08:45:00	2026-12-09 11:08:57.598	Closed position profit (Demo)	DEMO_SEED	DEMO-56432318	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.599
cmxg0zee7010cc49gb1fvrgky	242	TX-20261209-ASFMFGU	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	744.7800	USD	POSTED	2026-12-08 08:48:00	2026-12-09 11:08:57.631	Closed position profit (Demo)	DEMO_SEED	DEMO-355083171	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.631
cmxg0zef3010hc49ghrb8yymn	243	TX-20261209-LJO5ZE4	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	156.8100	USD	POSTED	2026-12-08 06:05:00	2026-12-09 11:08:57.662	Closed position loss (Demo)	DEMO_SEED	DEMO-367924690	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.663
cmxg0zefx010mc49g13sacv6o	244	TX-20261209-HMJYPJG	cmxg0zc5c00o2c49gsahjcc90	DEPOSIT	DEPOSIT	CREDIT	8851.4400	USD	POSTED	2026-12-08 10:49:00	2026-12-09 11:08:57.693	Bank transfer deposit (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.694
cmxg0zeha010rc49gnyr9n9x2	245	TX-20261209-EJPRRQG	cmxg0zc5c00o2c49gsahjcc90	WITHDRAWAL	WITHDRAWAL	DEBIT	3414.1300	USD	POSTED	2026-12-08 12:40:00	2026-12-09 11:08:57.742	Withdrawal to bank account (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.743
cmxg0zei6010wc49ge2882fer	246	TX-20261209-ARLDWI4	cmxg0zc5c00o2c49gsahjcc90	TRADING_PROFIT	TRADING_PROFIT	CREDIT	404.5500	USD	POSTED	2026-12-09 08:07:00	2026-12-09 11:08:57.773	Closed position profit (Demo)	DEMO_SEED	DEMO-500478440	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.774
cmxg0zej10111c49gmd1oaoke	247	TX-20261209-EXDC0BC	cmxg0zc5c00o2c49gsahjcc90	TRADING_LOSS	TRADING_LOSS	DEBIT	216.0800	USD	POSTED	2026-12-09 06:01:00	2026-12-09 11:08:57.804	Closed position loss (Demo)	DEMO_SEED	DEMO-238189850	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.805
cmxg0zekd0116c49grcm508sn	248	TX-20261209-E1IVYWQ	cmxg0zc5c00o2c49gsahjcc90	FEE	FEE	DEBIT	15.0000	USD	POSTED	2026-11-19 11:08:48.661	2026-12-09 11:08:57.852	Monthly account fee (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.853
cmxg0zelk011lc49gn1wpjtkl	249	TX-20261209-ZVYVYSB	cmxg0zc5c00o2c49gsahjcc90	BONUS	BONUS	CREDIT	100.0000	USD	POSTED	2026-10-30 11:08:48.661	2026-12-09 11:08:57.895	Loyalty bonus (Demo)	DEMO_SEED	\N	\N	\N	t	\N	\N	\N	\N	\N	2026-12-09 11:08:57.896
cmxg4rka6001rpl657snquax6	250	TX-20261209-FO2AMRX	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 12:54:50.38	2026-12-09 12:54:50.735	API test deposit	ADMIN_MANUAL	\N	fad869d2-57b1-4b84-8a6b-e97bca3e2277	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 12:54:50.478
cmxg4rlc8001ypl655tlpzx7c	251	TX-20261209-OUUVNI5	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-09 12:54:51.764	2026-12-09 12:54:51.847	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:54:51.848
cmxg4rlhj0024pl65315cmp8q	252	RV-20261209-0ITBJTD	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-09 12:54:52.038	2026-12-09 12:54:52.038	Reversal of TX-20261209-OUUVNI5: API test reversal	CORRECTION	\N	\N	cmxg4rlc8001ypl655tlpzx7c	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:54:52.039
cmxg4rpbi002kpl65ixftxkc8	253	TX-20261209-LSFQAW4	cmxg4rp1n002fpl65akvk61l0	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 12:54:56.895	2026-12-09 12:54:57.005	API test real deposit	ADMIN_MANUAL	BANK-REF-TEST-1	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:54:57.006
cmxg4rsx10037pl65wpy7257a	254	TX-20261209-I2I7ADR	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	300.0000	USD	POSTED	2026-12-09 12:55:01.646	2026-12-09 12:55:01.668	Deposit request DR-20261209-PVVVM8I	DEPOSIT_REQUEST	DEMO-BANK-1	req:cmxg4rsfe002qpl654rpxd2se	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:55:01.67
cmxg4s7in004xpl6592p3hd2v	255	TX-20261209-EIGRXGS	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 12:55:20.524	2026-12-09 12:55:20.768	API test deposit	ADMIN_MANUAL	\N	36b7c783-60e8-451b-b1a8-c09a5bb8fae3	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 12:55:20.591
cmxg4s7s50054pl65kty8o6lv	256	TX-20261209-PL3SSU9	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-09 12:55:20.881	2026-12-09 12:55:20.931	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:55:20.933
cmxg4s7xu005apl6541w4j9po	257	RV-20261209-KPKDEX9	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-09 12:55:21.137	2026-12-09 12:55:21.137	Reversal of TX-20261209-PL3SSU9: API test reversal	CORRECTION	\N	\N	cmxg4s7s50054pl65kty8o6lv	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:55:21.138
cmxg4sch1005qpl65k0vy8gpp	258	TX-20261209-LZHQJDL	cmxg4scbe005lpl657hlaiqod	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 12:55:26.931	2026-12-09 12:55:27.012	API test real deposit	ADMIN_MANUAL	BANK-REF-TEST-1	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:55:27.013
cmxg4tf7x001tpl5js6pkv7cj	260	TX-20261209-OBNU1NL	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 12:56:17.117	2026-12-09 12:56:17.492	API test deposit	ADMIN_MANUAL	\N	bd2fd962-c4da-4e82-8ea6-c12c7cfe1d29	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 12:56:17.229
cmxg4tfyh0020pl5jj9l28470	261	TX-20261209-E20NQVP	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-09 12:56:18.131	2026-12-09 12:56:18.184	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:56:18.185
cmxg4tg3y0026pl5j8oy50aaz	262	RV-20261209-EOXHULZ	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-09 12:56:18.381	2026-12-09 12:56:18.381	Reversal of TX-20261209-E20NQVP: API test reversal	CORRECTION	\N	\N	cmxg4tfyh0020pl5jj9l28470	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:56:18.382
cmxg4tjbu002mpl5jjrhzl37n	263	TX-20261209-ES8G0H8	cmxg4tj5e002hpl5ju87j03zu	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 12:56:22.456	2026-12-09 12:56:22.554	API test real deposit	ADMIN_MANUAL	BANK-REF-TEST-1	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:56:22.555
cmxg4ufhj000xpl5w1boyczub	265	TX-20261209-YDUNMEW	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 12:57:04.061	2026-12-09 12:57:04.494	API test deposit	ADMIN_MANUAL	\N	2f564c74-d736-4d90-bc54-e88b627fdc10	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 12:57:04.231
cmxg4ugib001cpl5w88ozfwt1	266	TX-20261209-KVFXLLU	cmxg4ugay0017pl5w7wes0o06	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 12:57:05.46	2026-12-09 12:57:05.554	API test real deposit	ADMIN_MANUAL	BANK-REF-TEST-1	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:57:05.555
cmxg4v41z001tpl5jgvu9rjjw	268	TX-20261209-TA0WGRD	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 12:57:35.968	2026-12-09 12:57:36.288	API test deposit	ADMIN_MANUAL	\N	b008a1ff-fddb-4d9e-a268-9138fa3ee435	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 12:57:36.071
cmxg4v4d50020pl5jkhcqmaaa	269	TX-20261209-Y0JNMUX	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-09 12:57:36.401	2026-12-09 12:57:36.472	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:57:36.473
cmxg4v4hj0026pl5jb4fwdzp7	270	RV-20261209-LIT0GSB	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-09 12:57:36.63	2026-12-09 12:57:36.63	Reversal of TX-20261209-Y0JNMUX: API test reversal	CORRECTION	\N	\N	cmxg4v4d50020pl5jkhcqmaaa	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:57:36.632
cmxg4v74w002mpl5j0xvs6mxw	271	TX-20261209-SF6YRXY	cmxg4v6yx002hpl5jla1ftbgm	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 12:57:39.975	2026-12-09 12:57:40.063	API test real deposit	ADMIN_MANUAL	BANK-REF-2e573655	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:57:40.065
cmxg4v7vb0039pl5j0hpt913s	272	TX-20261209-R7FBN4Y	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	300.0000	USD	POSTED	2026-12-09 12:57:41.005	2026-12-09 12:57:41.014	Deposit request DR-20261209-NXZZYR0	DEPOSIT_REQUEST	DEMO-BANK-955b8e45	req:cmxg4v7oj002spl5j73978ndd	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:57:41.015
cmxg4vr4u001tpl5jnkngcay6	273	TX-20261209-VLY0AEX	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 12:58:05.906	2026-12-09 12:58:06.193	API test deposit	ADMIN_MANUAL	\N	7781b7c5-328a-4354-aa4e-21d2a1560fb1	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 12:58:05.982
cmxg4vrt60020pl5jg3ws3x20	274	TX-20261209-CBAC0RI	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-09 12:58:06.831	2026-12-09 12:58:06.857	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:58:06.858
cmxg4vrxs0026pl5jv0a72hj4	275	RV-20261209-W4PFQAP	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-09 12:58:07.023	2026-12-09 12:58:07.023	Reversal of TX-20261209-CBAC0RI: API test reversal	CORRECTION	\N	\N	cmxg4vrt60020pl5jg3ws3x20	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:58:07.025
cmxg4vuki002mpl5jmouhu2e3	276	TX-20261209-WNSUIVN	cmxg4vue0002hpl5j08z4wfs2	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 12:58:10.374	2026-12-09 12:58:10.433	API test real deposit	ADMIN_MANUAL	BANK-REF-24db38b7	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:58:10.434
cmxg4vva40039pl5jbprigbve	277	TX-20261209-ILZJ8JZ	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	300.0000	USD	POSTED	2026-12-09 12:58:11.342	2026-12-09 12:58:11.354	Deposit request DR-20261209-RL90EEO	DEPOSIT_REQUEST	DEMO-BANK-1b29a8e2	req:cmxg4vv3v002spl5j8nmemtf2	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:58:11.356
cmxg4wgzs0026pl5jrviojkxf	280	RV-20261209-G8HHP0O	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-09 12:58:39.495	2026-12-09 12:58:39.495	Reversal of TX-20261209-A0UGB0J: API test reversal	CORRECTION	\N	\N	cmxg4wguy0020pl5j5jtu5t9g	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:58:39.496
cmxg4wg0n001tpl5jcs1kehcr	278	TX-20261209-NGZVVCT	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 12:58:38.157	2026-12-09 12:58:38.459	API test deposit	ADMIN_MANUAL	\N	d8992e47-ccc2-40ef-b13b-5d79447cadcd	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 12:58:38.231
cmxg4wguy0020pl5j5jtu5t9g	279	TX-20261209-A0UGB0J	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-09 12:58:39.284	2026-12-09 12:58:39.32	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:58:39.322
cmxg4wmci002mpl5jgndwd7ff	281	TX-20261209-IQ3GSCI	cmxg4wlwv002hpl5j3v6go59e	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 12:58:46.223	2026-12-09 12:58:46.432	API test real deposit	ADMIN_MANUAL	BANK-REF-91d9f3d8	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:58:46.434
cmxg4wnx30039pl5jzv014006	282	TX-20261209-OLLXWXY	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	300.0000	USD	POSTED	2026-12-09 12:58:48.455	2026-12-09 12:58:48.469	Deposit request DR-20261209-XLRLEEY	DEPOSIT_REQUEST	DEMO-BANK-3347f51b	req:cmxg4wnlo002spl5j8uuevvpb	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:58:48.471
cmxg4xaiz001tpl5wx3wdbi5b	283	TX-20261209-WYM00LR	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 12:59:17.713	2026-12-09 12:59:17.994	API test deposit	ADMIN_MANUAL	\N	ce625ee2-f73b-4b36-b73d-458476322188	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 12:59:17.771
cmxg4xaub0020pl5wfzbvesxx	284	TX-20261209-D6ML5MF	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-09 12:59:18.138	2026-12-09 12:59:18.178	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:59:18.18
cmxg4xayp0026pl5wjjlw142g	285	RV-20261209-6FG0EG5	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-09 12:59:18.336	2026-12-09 12:59:18.336	Reversal of TX-20261209-D6ML5MF: API test reversal	CORRECTION	\N	\N	cmxg4xaub0020pl5wfzbvesxx	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:59:18.338
cmxg4xdxi002mpl5w8aa0pwjv	286	TX-20261209-EORBKTR	cmxg4xdqg002hpl5wbhsis45l	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 12:59:22.121	2026-12-09 12:59:22.182	API test real deposit	ADMIN_MANUAL	BANK-REF-2d0453be	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:59:22.183
cmxg4xesk0039pl5wnoft2uqi	287	TX-20261209-LV0ZSHM	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	300.0000	USD	POSTED	2026-12-09 12:59:23.284	2026-12-09 12:59:23.298	Deposit request DR-20261209-HDQ5FKY	DEPOSIT_REQUEST	DEMO-BANK-d69ce6d5	req:cmxg4xejm002spl5wq5im6t4o	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:59:23.3
cmxg4xwgf001tpl5jaoj7bq69	288	TX-20261209-WAFJ4OP	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 12:59:46.135	2026-12-09 12:59:46.356	API test deposit	ADMIN_MANUAL	\N	504a7e73-6ca7-4e4e-a70e-f8d6c26891b3	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 12:59:46.191
cmxg4xx1z0020pl5jcuia20zz	289	TX-20261209-JOX9U0D	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-09 12:59:46.928	2026-12-09 12:59:46.966	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:59:46.967
cmxg4xx5m0026pl5jsi9dk2lt	290	RV-20261209-4RRMIIN	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-09 12:59:47.097	2026-12-09 12:59:47.097	Reversal of TX-20261209-JOX9U0D: API test reversal	CORRECTION	\N	\N	cmxg4xx1z0020pl5jcuia20zz	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:59:47.098
cmxg4xzuz002mpl5jgnb3mxml	291	TX-20261209-KSPCPSH	cmxg4xzo8002hpl5jzsxps9ty	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 12:59:50.544	2026-12-09 12:59:50.602	API test real deposit	ADMIN_MANUAL	BANK-REF-37e6e4e5	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:59:50.603
cmxg4y0t00039pl5j1hy4y03l	292	TX-20261209-HOQBBHZ	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	300.0000	USD	POSTED	2026-12-09 12:59:51.811	2026-12-09 12:59:51.825	Deposit request DR-20261209-ISUAVIE	DEPOSIT_REQUEST	DEMO-BANK-8a94fe1e	req:cmxg4y0fc002spl5jjnozx9g5	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 12:59:51.828
cmxg5d3xq001tpn6664539goq	293	TX-20261209-R0WCHRT	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 13:11:35.681	2026-12-09 13:11:35.865	API test deposit	ADMIN_MANUAL	\N	9f3812d1-4e9f-4e60-a269-b462a760a844	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 13:11:35.726
cmxg5d4e80020pn66fufa6ynk	294	TX-20261209-QURBNP2	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-09 13:11:36.299	2026-12-09 13:11:36.32	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 13:11:36.321
cmxg5d4hh0026pn66w8htd207	295	RV-20261209-D0XYBKF	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-09 13:11:36.436	2026-12-09 13:11:36.436	Reversal of TX-20261209-QURBNP2: API test reversal	CORRECTION	\N	\N	cmxg5d4e80020pn66fufa6ynk	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 13:11:36.437
cmxg5d6j4002mpn664bd6orj5	296	TX-20261209-DLT0W0O	cmxg5d6cl002hpn66j201nxs0	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 13:11:39.031	2026-12-09 13:11:39.087	API test real deposit	ADMIN_MANUAL	BANK-REF-cec159cf	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 13:11:39.089
cmxg5d7320039pn66onnwdpay	297	TX-20261209-RRUHX0U	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	300.0000	USD	POSTED	2026-12-09 13:11:39.799	2026-12-09 13:11:39.805	Deposit request DR-20261209-RC6T8LB	DEPOSIT_REQUEST	DEMO-BANK-272283b7	req:cmxg5d6xt002spn664s8k5pmx	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 13:11:39.807
cmxg5jflh001tpn56ku4cy1tb	298	TX-20261209-RAPBLM0	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 13:16:30.744	2026-12-09 13:16:30.897	API test deposit	ADMIN_MANUAL	\N	4e898171-2783-4d50-808c-9fb12c0668c3	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 13:16:30.773
cmxg5jfzn0020pn56k3n9bp0g	299	TX-20261209-30JMHGI	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-09 13:16:31.257	2026-12-09 13:16:31.283	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 13:16:31.283
cmxg5jg2q0026pn562upqkd0w	300	RV-20261209-ESWYCFQ	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-09 13:16:31.394	2026-12-09 13:16:31.394	Reversal of TX-20261209-30JMHGI: API test reversal	CORRECTION	\N	\N	cmxg5jfzn0020pn56k3n9bp0g	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 13:16:31.394
cmxg5jhn8002epn56qfp7lk0c	301	TX-20261209-U2EPPXW	cmxg5d6cl002hpn66j201nxs0	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 13:16:33.384	2026-12-09 13:16:33.427	API test real deposit	ADMIN_MANUAL	BANK-REF-a871b38c	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 13:16:33.428
cmxg5ji3f0031pn5627btv4rt	302	TX-20261209-CPAN23E	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	300.0000	USD	POSTED	2026-12-09 13:16:34.003	2026-12-09 13:16:34.011	Deposit request DR-20261209-0JSGVD8	DEPOSIT_REQUEST	DEMO-BANK-aff82f5e	req:cmxg5jhyj002kpn56gbd3ta76	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 13:16:34.012
cmxg5jqit001tpn56sdkml0zt	303	TX-20261209-F9FBREI	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 13:16:44.891	2026-12-09 13:16:45.049	API test deposit	ADMIN_MANUAL	\N	d0a23aae-85a1-4670-90b2-d0e811681d30	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 13:16:44.933
cmxg5jqwj0020pn56kmcc5728	304	TX-20261209-ZFLZBH7	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-09 13:16:45.404	2026-12-09 13:16:45.426	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 13:16:45.427
cmxg5jqzb0026pn56cwwzzb1u	305	RV-20261209-TSNSNWZ	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-09 13:16:45.526	2026-12-09 13:16:45.526	Reversal of TX-20261209-ZFLZBH7: API test reversal	CORRECTION	\N	\N	cmxg5jqwj0020pn56kmcc5728	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 13:16:45.527
cmxg5jsk3002epn56f6j6envs	306	TX-20261209-D4GFF1H	cmxg5d6cl002hpn66j201nxs0	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 13:16:47.502	2026-12-09 13:16:47.571	API test real deposit	ADMIN_MANUAL	BANK-REF-31173532	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 13:16:47.572
cmxg5jt010031pn563ona3fkq	307	TX-20261209-9UAVBOO	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	300.0000	USD	POSTED	2026-12-09 13:16:48.139	2026-12-09 13:16:48.145	Deposit request DR-20261209-JVIWX7Y	DEPOSIT_REQUEST	DEMO-BANK-bf085162	req:cmxg5jsv2002kpn56xahszo7b	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 13:16:48.146
cmxgm732r001to06wddznu6lo	308	TX-20261209-BWCE07K	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 21:02:48.091	2026-12-09 21:02:48.342	API test deposit	ADMIN_MANUAL	\N	3ad17843-b4fa-4513-95d6-eaccfec054e1	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 21:02:48.147
cmxgm73sa0020o06wfsneel2x	309	TX-20261209-R7RTRQ8	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-09 21:02:49.041	2026-12-09 21:02:49.065	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 21:02:49.066
cmxgm73yk0026o06wlabg814d	310	RV-20261209-5EMQ6UK	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-09 21:02:49.291	2026-12-09 21:02:49.291	Reversal of TX-20261209-R7RTRQ8: API test reversal	CORRECTION	\N	\N	cmxgm73sa0020o06wfsneel2x	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 21:02:49.292
cmxgm76or002eo06w5js79gd8	311	TX-20261209-ISPH3H0	cmxg5d6cl002hpn66j201nxs0	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 21:02:52.752	2026-12-09 21:02:52.826	API test real deposit	ADMIN_MANUAL	BANK-REF-cd91bf20	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 21:02:52.827
cmxgm77io0031o06wylrudlek	312	TX-20261209-NGKXULN	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	300.0000	USD	POSTED	2026-12-09 21:02:53.891	2026-12-09 21:02:53.903	Deposit request DR-20261209-MPVBLLO	DEPOSIT_REQUEST	DEMO-BANK-5de4a773	req:cmxgm779b002ko06w7xjivupm	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 21:02:53.905
cmxgm9jso001to069u3qlrixg	313	TX-20261209-V0HLTDF	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-09 21:04:43.063	2026-12-09 21:04:43.284	API test deposit	ADMIN_MANUAL	\N	3c9f48f6-a70b-4a81-b016-b60c9644790f	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-09 21:04:43.128
cmxgm9ka90020o069407z0spj	314	TX-20261209-KW7EIXN	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-09 21:04:43.724	2026-12-09 21:04:43.76	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 21:04:43.761
cmxgm9l6c0026o069onwg28b0	315	RV-20261209-M419ZQE	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-09 21:04:44.908	2026-12-09 21:04:44.908	Reversal of TX-20261209-KW7EIXN: API test reversal	CORRECTION	\N	\N	cmxgm9ka90020o069407z0spj	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 21:04:44.915
cmxgm9qlm002eo069p9gatj5w	316	TX-20261209-GUTTOMG	cmxg5d6cl002hpn66j201nxs0	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-09 21:04:51.726	2026-12-09 21:04:51.939	API test real deposit	ADMIN_MANUAL	BANK-REF-2e17ba0e	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 21:04:51.945
cmxgm9vde0031o069w3lj68m5	317	TX-20261209-549W0DA	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	300.0000	USD	POSTED	2026-12-09 21:04:58.116	2026-12-09 21:04:58.128	Deposit request DR-20261209-LICAYSI	DEPOSIT_REQUEST	DEMO-BANK-a86e8aa0	req:cmxgm9v3a002ko069280ebb56	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-09 21:04:58.13
cmxhyqrsw001tqc6l0hesmd8h	318	TX-20261210-X8AGPAM	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-10 19:41:48.189	2026-12-10 19:41:48.363	API test deposit	ADMIN_MANUAL	\N	a98fb04e-952a-44bd-b813-8f888651eaf7	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-10 19:41:48.224
cmxhyqs980020qc6lpf5a4m1s	319	TX-20261210-FTKR6WD	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-10 19:41:48.77	2026-12-10 19:41:48.811	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-10 19:41:48.813
cmxhyqsdt0026qc6l7u9etcj1	320	RV-20261210-7I6IVDG	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-10 19:41:48.976	2026-12-10 19:41:48.976	Reversal of TX-20261210-FTKR6WD: API test reversal	CORRECTION	\N	\N	cmxhyqs980020qc6lpf5a4m1s	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-10 19:41:48.977
cmxhywvr4002eqc6lgno9glv0	321	TX-20261210-VJJRT0U	cmxg5d6cl002hpn66j201nxs0	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-10 19:46:30.945	2026-12-10 19:46:33.278	API test real deposit	ADMIN_MANUAL	BANK-REF-959c2dfe	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-10 19:46:33.28
cmxhzk2m4003xqc5j1l9spqq1	322	TX-20261210-RNY2UCO	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-10 20:04:35.213	2026-12-10 20:04:35.388	API test deposit	ADMIN_MANUAL	\N	c447b6da-1418-4a7b-a0ea-379829ece19c	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-10 20:04:35.261
cmxhzk30w0044qc5jk5tt8qnh	323	TX-20261210-BGAMYR2	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-10 20:04:35.758	2026-12-10 20:04:35.792	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-10 20:04:35.793
cmxhzk33y004aqc5jwlih8v0r	324	RV-20261210-XQT0X0D	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-10 20:04:35.902	2026-12-10 20:04:35.902	Reversal of TX-20261210-BGAMYR2: API test reversal	CORRECTION	\N	\N	cmxhzk30w0044qc5jk5tt8qnh	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-10 20:04:35.903
cmxhzk4pp004iqc5j8d4prlw1	325	TX-20261210-V703AVC	cmxg5d6cl002hpn66j201nxs0	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-10 20:04:37.934	2026-12-10 20:04:37.981	API test real deposit	ADMIN_MANUAL	BANK-REF-b8924123	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-10 20:04:37.982
cmxhzm5ac003xqc564e9sz9a8	326	TX-20261210-PDAUED9	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	6000.1234	USD	POSTED	2026-12-10 20:06:12	2026-12-10 20:06:12.164	API test deposit	ADMIN_MANUAL	\N	790f9468-7455-4806-9832-a994c228149f	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	cmxg0z7ga0001c49gb05a8unn	\N	\N	2026-12-10 20:06:12.036
cmxhzm5q90044qc56lrmjc294	327	TX-20261210-XVEHFT6	cmxg0z7hk000ec49gw00ker8c	BALANCE_CREDIT	BALANCE_CREDIT	CREDIT	25.0000	USD	POSTED	2026-12-10 20:06:12.585	2026-12-10 20:06:12.608	API test credit	ADMIN_MANUAL	\N	\N	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-10 20:06:12.609
cmxhzm5u5004aqc56if26i4f5	328	RV-20261210-ZV0LU5R	cmxg0z7hk000ec49gw00ker8c	REVERSAL	BALANCE_CREDIT	DEBIT	25.0000	USD	POSTED	2026-12-10 20:06:12.749	2026-12-10 20:06:12.749	Reversal of TX-20261210-XVEHFT6: API test reversal	CORRECTION	\N	\N	cmxhzm5q90044qc56lrmjc294	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-10 20:06:12.75
cmxhzm7lx004iqc56lenkan3x	329	TX-20261210-SF2DXEP	cmxg5d6cl002hpn66j201nxs0	DEPOSIT	DEPOSIT	CREDIT	100.0000	USD	POSTED	2026-12-10 20:06:14.986	2026-12-10 20:06:15.044	API test real deposit	ADMIN_MANUAL	BANK-REF-bd012c3c	\N	\N	f	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-10 20:06:15.045
cmxhzm897005aqc5651x4i6rf	330	TX-20261210-0R5RNMB	cmxg0z7hk000ec49gw00ker8c	DEPOSIT	DEPOSIT	CREDIT	300.0000	USD	POSTED	2026-12-10 20:06:15.876	2026-12-10 20:06:15.883	Deposit request DR-20261210-0MI5TTE	DEPOSIT_REQUEST	DEMO-BANK-93f619ff	req:cmxhzm7zb004oqc56dxwrt497	\N	t	\N	cmxg0z7gn0005c49gp98srwvt	\N	\N	\N	2026-12-10 20:06:15.884
\.


--
-- Data for Name: LegalDocument; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."LegalDocument" (id, slug, "titleAr", "titleEn", "bodyAr", "bodyEn", version, "isPublished", "updatedAt") FROM stdin;
cmxg0z4kq001uc4w49agrgsc5	privacy	سياسة الخصوصية	Privacy policy	مسودة: يجب استبدال هذا النص بالوثيقة القانونية المعتمدة الخاصة بالشركة المشغّلة قبل النشر.	Draft: replace this text with the operating company's approved legal document before publishing.	draft	f	2026-12-09 11:08:44.907
cmxg0z4l7001vc4w4tnp7lfq2	terms	الشروط والأحكام	Terms and conditions	مسودة: يجب استبدال هذا النص بالوثيقة القانونية المعتمدة الخاصة بالشركة المشغّلة قبل النشر.	Draft: replace this text with the operating company's approved legal document before publishing.	draft	f	2026-12-09 11:08:44.924
cmxg0z4lh001wc4w4lprr7yr0	risk	سياسة الإفصاح عن المخاطر	Risk disclosure policy	مسودة: يجب استبدال هذا النص بالوثيقة القانونية المعتمدة الخاصة بالشركة المشغّلة قبل النشر.	Draft: replace this text with the operating company's approved legal document before publishing.	draft	f	2026-12-09 11:08:44.933
cmxg0z4ls001xc4w461njhc37	funds	سياسة الإيداع والسحب	Deposit and withdrawal policy	مسودة: يجب استبدال هذا النص بالوثيقة القانونية المعتمدة الخاصة بالشركة المشغّلة قبل النشر.	Draft: replace this text with the operating company's approved legal document before publishing.	draft	f	2026-12-09 11:08:44.944
\.


--
-- Data for Name: LoginSession; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."LoginSession" (id, "userId", "tokenHash", ip, "userAgent", "rememberMe", "twoFactorPassed", "stepUpAt", "createdAt", "lastSeenAt", "expiresAt", "revokedAt") FROM stdin;
cmxg4rcgz0001pl65m96y933r	cmxg0z9pr00b7c49gdtwhnhli	f332b4f3f5728ea4cc2a40b5f670313bce207a86ac01c8a7009df94d6ccc2ea5	172.23.0.1	node	f	t	\N	2026-12-09 12:54:40.355	2026-12-09 12:54:40.355	2026-12-10 00:54:40.35	\N
cmxg4rcr2000fpl65bnigkth6	cmxg0z7h3000bc49gc5bu0t6r	ffc64940cee3753912e36a54b47af150a8f6c722810df46c2db2a701a58e02b9	172.23.0.1	node	f	t	\N	2026-12-09 12:54:40.718	2026-12-09 12:54:40.718	2026-12-10 00:54:40.717	\N
cmxg4rcmo0005pl65ozit8aj1	cmxg0z7ga0001c49gb05a8unn	8d9d802112dd2e45d258f6823b8e4191093e20bcee6c390e7c84df68ba894b1b	172.23.0.1	node	f	t	2026-12-09 12:54:40.742	2026-12-09 12:54:40.56	2026-12-09 12:54:40.56	2026-12-10 00:54:40.558	\N
cmxg4rcnl0009pl65ye8gss8m	cmxg0z7gn0005c49gp98srwvt	f18830203fb03dbe8207e44c49119bf2e2f04970620e4901a54387d38a9e631e	172.23.0.1	node	f	t	2026-12-09 12:54:40.804	2026-12-09 12:54:40.593	2026-12-09 12:54:40.593	2026-12-10 00:54:40.592	\N
cmxg4rcq6000dpl65wft877my	cmxg0z7gx0009c49g0r9nsqwp	9319bd5f3d4fc12a130dfdf1a9e1b5c93b54b753802a3a972542a02f3aaccfda	172.23.0.1	node	f	t	2026-12-09 12:54:40.887	2026-12-09 12:54:40.686	2026-12-09 12:54:40.686	2026-12-10 00:54:40.684	\N
cmxg4rcso000lpl65o0m1idks	cmxg0z7gr0007c49g36f3g6ir	80e84be323c772f31b1de3c85645be5fa11d45af16851faff0cd6a0f6753304f	172.23.0.1	node	f	t	2026-12-09 12:54:40.889	2026-12-09 12:54:40.777	2026-12-09 12:54:40.777	2026-12-10 00:54:40.775	\N
cmxg4reyv0012pl652p9bqc19	cmxg0z7gr0007c49g36f3g6ir	f28dc7e37f8324de9783e786173036457c09d7fe0162578f00d902169469ca26	172.23.0.1	node	f	f	\N	2026-12-09 12:54:43.592	2026-12-09 12:54:43.592	2026-12-10 00:54:43.59	\N
cmxg4rjke001npl65bf6c77fr	cmxg0zc5100nzc49gzg0l5c08	218e7bdb97eb7f2eed4dd22fef3867286bd4771acc87aee92a862f71843aef10	172.23.0.1	node	f	t	\N	2026-12-09 12:54:49.55	2026-12-09 12:54:49.55	2026-12-10 00:54:49.549	\N
cmxg4s520003kpl65u7tzxkwb	cmxg0z9pr00b7c49gdtwhnhli	47db8b23b16739db88fa41e9b314a3fc6a2a62210870612aec2da31b58a95471	172.23.0.1	node	f	t	\N	2026-12-09 12:55:17.4	2026-12-09 12:55:17.4	2026-12-10 00:55:17.398	\N
cmxg4s536003opl65jkcpjcaz	cmxg0z7ga0001c49gb05a8unn	c79ddc40d649b99365efe0a2ea06db1ab9517489ffedbb80e4eceb85b0db4ab6	172.23.0.1	node	f	t	2026-12-09 12:55:17.55	2026-12-09 12:55:17.442	2026-12-09 12:55:17.442	2026-12-10 00:55:17.44	\N
cmxg4s545003spl65up8igx5i	cmxg0z7gn0005c49gp98srwvt	1414ee331e9fafa84278112626afffa1377dbb75d9319cfeab1a67656dfda132	172.23.0.1	node	f	t	2026-12-09 12:55:17.612	2026-12-09 12:55:17.476	2026-12-09 12:55:17.476	2026-12-10 00:55:17.474	\N
cmxg4s5ft0040pl65etm2tsfh	cmxg0z7h3000bc49gc5bu0t6r	ba57944b1a1abb4843151e9b2e5f3859bf72f94a01ab9386fec799acb62a9cb5	172.23.0.1	node	f	t	\N	2026-12-09 12:55:17.898	2026-12-09 12:55:17.898	2026-12-10 00:55:17.896	\N
cmxg4s5g00042pl65yaktofk0	cmxg0z7gx0009c49g0r9nsqwp	ac286046837600bdd4f39fd0670748c3fa60f7736b69cc5d97381ca2f8d555f2	172.23.0.1	node	f	t	2026-12-09 12:55:17.956	2026-12-09 12:55:17.904	2026-12-09 12:55:17.904	2026-12-10 00:55:17.903	\N
cmxg4s5hb0048pl65ax8c6rar	cmxg0z7gr0007c49g36f3g6ir	b5ce7dfb2c0a33c17d26feb96cfdd923f99c8004e618c94ecfdb76d4132f8f35	172.23.0.1	node	f	t	2026-12-09 12:55:18.011	2026-12-09 12:55:17.951	2026-12-09 12:55:17.951	2026-12-10 00:55:17.95	\N
cmxg4s6ta004lpl65sh7oojj7	cmxg0z7gr0007c49g36f3g6ir	052f02e84cb586e62f800bf20926620e71be23f765d0c3785c9ea7c3444c34ee	172.23.0.1	node	f	f	\N	2026-12-09 12:55:19.679	2026-12-09 12:55:19.679	2026-12-10 00:55:19.677	\N
cmxg4t90z0001pl5jrs6aby6j	cmxg0z7h3000bc49gc5bu0t6r	f90387357b77758371fd1f786ce21f01424f318a821cf3f70dbc2a694a140a0a	172.23.0.1	node	f	t	\N	2026-12-09 12:56:09.203	2026-12-09 12:56:09.203	2026-12-10 00:56:09.2	\N
cmxg4t9960005pl5jb1q3fcer	cmxg0z7gx0009c49g0r9nsqwp	4843c9b0441c5686edf8e0df1d4b400e483d69a004e33a95e5c2975a0b01955c	172.23.0.1	node	f	t	2026-12-09 12:56:09.632	2026-12-09 12:56:09.498	2026-12-09 12:56:09.498	2026-12-10 00:56:09.496	\N
cmxg4t9dq000fpl5jrln7392h	cmxg0z9pr00b7c49gdtwhnhli	68b14d2bef10326170c6171874f07b008fe0f276846d1352de5ac6684ed4a4dc	172.23.0.1	node	f	t	\N	2026-12-09 12:56:09.663	2026-12-09 12:56:09.663	2026-12-10 00:56:09.661	\N
cmxg4t9bd0009pl5jkssud4kw	cmxg0z7gn0005c49gp98srwvt	7df546dc9338f042faefbb4fe569832676c3f552d5f201133ce26478be0cc31d	172.23.0.1	node	f	t	2026-12-09 12:56:09.735	2026-12-09 12:56:09.577	2026-12-09 12:56:09.577	2026-12-10 00:56:09.576	\N
cmxg4t9dp000dpl5jb3n6jolp	cmxg0z7gr0007c49g36f3g6ir	d22fbb8826e3cb444b29bd443c79558d9a38091b17e03258a0e2c8fc43e1fdfb	172.23.0.1	node	f	t	2026-12-09 12:56:09.745	2026-12-09 12:56:09.661	2026-12-09 12:56:09.661	2026-12-10 00:56:09.659	\N
cmxg4t9fy000npl5j9tqjbtpp	cmxg0z7ga0001c49gb05a8unn	a88be5ffb7959168d6e8edfcbac343b28d88d77b524ab00ec21c08d306f8f79b	172.23.0.1	node	f	t	2026-12-09 12:56:09.826	2026-12-09 12:56:09.742	2026-12-09 12:56:09.742	2026-12-10 00:56:09.741	\N
cmxg4tbt90012pl5junpzwzv8	cmxg0z7gr0007c49g36f3g6ir	db8bf51a189febb91cba50a86740d995c8963d2bc7ed2f652be3572507e5b8c1	172.23.0.1	node	f	f	\N	2026-12-09 12:56:12.813	2026-12-09 12:56:12.813	2026-12-10 00:56:12.811	\N
cmxg4td4w001ppl5jznqulvst	cmxg0zc5100nzc49gzg0l5c08	6ea7c9b0a970e39f12b7b8f9166b701bb636e58786b53d8003e537d60a112c8a	172.23.0.1	node	f	t	\N	2026-12-09 12:56:14.528	2026-12-09 12:56:14.528	2026-12-10 00:56:14.527	\N
cmxg4ueil0001pl5wl4mae2wi	cmxg0z9pr00b7c49gdtwhnhli	c49df35d481743965f8621ecf92a997bbee4f2174c351f261e96f53bed78d257	172.23.0.1	node	f	t	\N	2026-12-09 12:57:02.973	2026-12-09 12:57:02.973	2026-12-10 00:57:02.97	\N
cmxg4uene0009pl5wer68upi1	cmxg0z7h3000bc49gc5bu0t6r	5cf11aa4823803e59a0b60d1c1790cf6fcd7f74c77cdc73bdb51c2ffb7ae26dc	172.23.0.1	node	f	t	\N	2026-12-09 12:57:03.146	2026-12-09 12:57:03.146	2026-12-10 00:57:03.14	\N
cmxg4uekf0005pl5wsfdnqgeb	cmxg0z7gr0007c49g36f3g6ir	86345357cf60acc798a45c85e71475cb44323442eb99dc0c8672944de6df3ace	172.23.0.1	node	f	t	2026-12-09 12:57:03.233	2026-12-09 12:57:03.039	2026-12-09 12:57:03.039	2026-12-10 00:57:03.037	\N
cmxg4ueoq000dpl5w8cwubl1y	cmxg0z7gx0009c49g0r9nsqwp	d299d61afb1d6fc54983230f9f738475dfb0e7407f9e28aa4d8f071b1a831d5b	172.23.0.1	node	f	t	2026-12-09 12:57:03.328	2026-12-09 12:57:03.189	2026-12-09 12:57:03.189	2026-12-10 00:57:03.187	\N
cmxg4uetq000lpl5wqrcjz0py	cmxg0z7gn0005c49gp98srwvt	1399f0bc7817190c267c4ce2c0ef72cd06c69c6d917530beea578f0e984bbf97	172.23.0.1	node	f	t	2026-12-09 12:57:03.522	2026-12-09 12:57:03.374	2026-12-09 12:57:03.374	2026-12-10 00:57:03.371	\N
cmxg4ueuu000ppl5wt689qtg6	cmxg0z7ga0001c49gb05a8unn	02552f189d332e269869e4c03c83317c7526ae5278be752ec92f2461497a2239	172.23.0.1	node	f	t	2026-12-09 12:57:03.534	2026-12-09 12:57:03.414	2026-12-09 12:57:03.414	2026-12-10 00:57:03.412	\N
cmxg4v0zy0001pl5j7g5wm976	cmxg0z7h3000bc49gc5bu0t6r	59697dee0eb9d633ded0b38e2c22599c2ba747bfbb2fcb8111f29ef5f3056e06	172.23.0.1	node	f	t	\N	2026-12-09 12:57:32.111	2026-12-09 12:57:32.111	2026-12-10 00:57:32.109	\N
cmxg4v1110005pl5jkpul31wi	cmxg0z7gx0009c49g0r9nsqwp	6ffd9e0a228d31c17cbe6639e66fd436381dc6bea12dc10b60039294d7b78504	172.23.0.1	node	f	t	2026-12-09 12:57:32.232	2026-12-09 12:57:32.15	2026-12-09 12:57:32.15	2026-12-10 00:57:32.148	\N
cmxg4v164000bpl5jkbovqdce	cmxg0z9pr00b7c49gdtwhnhli	fb34dbcc401634bd76c41fe7fa746bda481f0d27dae7387d57fe83022d1efc17	172.23.0.1	node	f	t	\N	2026-12-09 12:57:32.332	2026-12-09 12:57:32.332	2026-12-10 00:57:32.33	\N
cmxg4v17l000fpl5jfukwphmh	cmxg0z7ga0001c49gb05a8unn	3869577b2e4c91e4efe105f095303ecf61884cb11e516694a0b5dae1c74400f8	172.23.0.1	node	f	t	2026-12-09 12:57:32.442	2026-12-09 12:57:32.385	2026-12-09 12:57:32.385	2026-12-10 00:57:32.384	\N
cmxg4v198000jpl5j8iv2f11s	cmxg0z7gr0007c49g36f3g6ir	78cd398ab13ae2acf55de6c716e3e871ad14ed679187a1272f6d5026f939b582	172.23.0.1	node	f	t	2026-12-09 12:57:32.527	2026-12-09 12:57:32.444	2026-12-09 12:57:32.444	2026-12-10 00:57:32.443	\N
cmxg4v1al000ppl5jg1r7xytw	cmxg0z7gn0005c49gp98srwvt	cfd87ebb163be2b9377677ed43455fda28b66d7b45681833c705761bd2ded8ae	172.23.0.1	node	f	t	2026-12-09 12:57:32.539	2026-12-09 12:57:32.493	2026-12-09 12:57:32.493	2026-12-10 00:57:32.492	\N
cmxg4v2ql0012pl5j9dw8rkcr	cmxg0z7gr0007c49g36f3g6ir	01d86c6b638060f6ed32e67b2581f9140edd6792386d00d091afd0ae8da2a96f	172.23.0.1	node	f	f	\N	2026-12-09 12:57:34.366	2026-12-09 12:57:34.366	2026-12-10 00:57:34.364	\N
cmxg4v3ma001ppl5jldv9upaq	cmxg0zc5100nzc49gzg0l5c08	ede0307387ce3af3d6f82e71c2d2058afeaaacc966466f767622632ece1b3f3c	172.23.0.1	node	f	t	\N	2026-12-09 12:57:35.506	2026-12-09 12:57:35.506	2026-12-10 00:57:35.505	\N
cmxg4voha0003pl5j17359b3e	cmxg0z7h3000bc49gc5bu0t6r	66e42382549d5c8f5733391897a7a9236b140a8a199b716ce0f18486a0184eca	172.23.0.1	node	f	t	\N	2026-12-09 12:58:02.542	2026-12-09 12:58:02.542	2026-12-10 00:58:02.541	\N
cmxg4voj10009pl5jeq1zmrzv	cmxg0z7gr0007c49g36f3g6ir	d2665d39c7ab81192448624b42a50bd21e6c82fe17e704c838bc274078acc7e0	172.23.0.1	node	f	t	2026-12-09 12:58:02.751	2026-12-09 12:58:02.605	2026-12-09 12:58:02.605	2026-12-10 00:58:02.604	\N
cmxg4vpul0012pl5jjh1wlk00	cmxg0z7gr0007c49g36f3g6ir	cbc54e5f0a7ab96ebf0639b4c18ac910ad27d3f6b19a92c494f1914b39de54fe	172.23.0.1	node	f	f	\N	2026-12-09 12:58:04.317	2026-12-09 12:58:04.317	2026-12-10 00:58:04.316	\N
cmxg4vojw000bpl5jzgxr0tr3	cmxg0z9pr00b7c49gdtwhnhli	c4d79cef134bc2636f84cc31c3202f37b9551519ab642257a17b0af37b0953bb	172.23.0.1	node	f	t	\N	2026-12-09 12:58:02.636	2026-12-09 12:58:02.636	2026-12-10 00:58:02.635	\N
cmxg4voh60001pl5j12prh95d	cmxg0z7ga0001c49gb05a8unn	9a8f08e8fa535a9560429164e11650dd5be669a3133462201501568baa2fd5a7	172.23.0.1	node	f	t	2026-12-09 12:58:02.673	2026-12-09 12:58:02.538	2026-12-09 12:58:02.538	2026-12-10 00:58:02.536	\N
cmxg4vok2000dpl5jg2d57jgg	cmxg0z7gn0005c49gp98srwvt	695c43468001b0270f08914ccf401e4b788afbf6bbb1c700c5d48e864be292d7	172.23.0.1	node	f	t	2026-12-09 12:58:02.739	2026-12-09 12:58:02.642	2026-12-09 12:58:02.642	2026-12-10 00:58:02.641	\N
cmxg4vom3000npl5jerpa2jwu	cmxg0z7gx0009c49g0r9nsqwp	c1b9d75e0847a9f7fe289d908560c457c4181c0de3ab30fee04da675f0054816	172.23.0.1	node	f	t	2026-12-09 12:58:02.796	2026-12-09 12:58:02.715	2026-12-09 12:58:02.715	2026-12-10 00:58:02.714	\N
cmxg4vqqf001ppl5j0g19w0zy	cmxg0zc5100nzc49gzg0l5c08	6dd6b4ea3963ecd4097a0a1d6d63c704b434283f513063816a61b71a0a964072	172.23.0.1	node	f	t	\N	2026-12-09 12:58:05.464	2026-12-09 12:58:05.464	2026-12-10 00:58:05.462	\N
cmxg4wczf0001pl5jd55515hs	cmxg0z9pr00b7c49gdtwhnhli	69f76c41c04b4dec9bd5face52b3b8cf37557fcc9882a6efbfb13e12d4099ea9	172.23.0.1	node	f	t	\N	2026-12-09 12:58:34.299	2026-12-09 12:58:34.299	2026-12-10 00:58:34.298	\N
cmxg4wd520005pl5j1czxp1hc	cmxg0z7ga0001c49gb05a8unn	9702509fa6920ac5ff24aa1c88bb128edbf8d67394b34d27f6a3a76ffc4c2edc	172.23.0.1	node	f	t	2026-12-09 12:58:34.653	2026-12-09 12:58:34.502	2026-12-09 12:58:34.502	2026-12-10 00:58:34.5	\N
cmxg4wd7s0009pl5jsygsc597	cmxg0z7gx0009c49g0r9nsqwp	de293e697b7c2c9ff61880e89bc12ab2336c4ee0ebc029ea454c2223f05566dd	172.23.0.1	node	f	t	2026-12-09 12:58:34.665	2026-12-09 12:58:34.6	2026-12-09 12:58:34.6	2026-12-10 00:58:34.599	\N
cmxg4wdao000lpl5jhf20o0go	cmxg0z7h3000bc49gc5bu0t6r	381fa96ea54f99082ab95a1da0d4dbc3bc9dc61af6930d87b944c5a511b7f756	172.23.0.1	node	f	t	\N	2026-12-09 12:58:34.661	2026-12-09 12:58:34.661	2026-12-10 00:58:34.659	\N
cmxg4wd9p000fpl5jrnf78pug	cmxg0z7gr0007c49g36f3g6ir	d6757e857f1b8189bb3ddda7ccd6bf646a60155bd9e5646dbcaa9142127d2705	172.23.0.1	node	f	t	2026-12-09 12:58:34.768	2026-12-09 12:58:34.669	2026-12-09 12:58:34.669	2026-12-10 00:58:34.667	\N
cmxg4wdb9000npl5jhlgh7zkz	cmxg0z7gn0005c49gp98srwvt	990fc48fa80e8518cf4bf2a4336ba8d38cd6a0598377619257a09ab3cdf6c2e3	172.23.0.1	node	f	t	2026-12-09 12:58:34.783	2026-12-09 12:58:34.725	2026-12-09 12:58:34.725	2026-12-10 00:58:34.724	\N
cmxg4weoo0012pl5j5vx6jzu9	cmxg0z7gr0007c49g36f3g6ir	2c9d388f6722978dac123d1d6f5c2c39699eabd767762ed2daa0b7b1e208c3c2	172.23.0.1	node	f	f	\N	2026-12-09 12:58:36.504	2026-12-09 12:58:36.504	2026-12-10 00:58:36.503	\N
cmxg4wfl3001ppl5jq7qif2sf	cmxg0zc5100nzc49gzg0l5c08	f14ab64255571ca84f5020f411ab3f0b7f7346a172556cb7137ee3cb62c27259	172.23.0.1	node	f	t	\N	2026-12-09 12:58:37.671	2026-12-09 12:58:37.671	2026-12-10 00:58:37.67	\N
cmxg4x7uu0001pl5w6j6aqrkc	cmxg0z7ga0001c49gb05a8unn	da86f465000405cc3b1067c334f57ac679bd9cbc22cfbc37b8aec531b8cd8c0f	172.23.0.1	node	f	t	2026-12-09 12:59:14.417	2026-12-09 12:59:14.31	2026-12-09 12:59:14.31	2026-12-10 00:59:14.308	\N
cmxg4x7yb0009pl5wcwi3gbgs	cmxg0z9pr00b7c49gdtwhnhli	b3e8e2e3204b21ee114d5632c4700794b61b6b99d395bb72d5aa6ceb919d5433	172.23.0.1	node	f	t	\N	2026-12-09 12:59:14.435	2026-12-09 12:59:14.435	2026-12-10 00:59:14.434	\N
cmxg4x800000npl5w500gy0pq	cmxg0z7h3000bc49gc5bu0t6r	1900ec05379a615458f08b53c6efb792d043d9f561cbf6c950f51e8b1c9a022e	172.23.0.1	node	f	t	\N	2026-12-09 12:59:14.496	2026-12-09 12:59:14.496	2026-12-10 00:59:14.494	\N
cmxg4x7xy0005pl5w0wrvsns0	cmxg0z7gn0005c49gp98srwvt	4891ef5b0ecfcfddb661380d2697f259254aabb35a94dbb9b00e856a42861cc7	172.23.0.1	node	f	t	2026-12-09 12:59:14.536	2026-12-09 12:59:14.423	2026-12-09 12:59:14.423	2026-12-10 00:59:14.421	\N
cmxg4x7yv000fpl5wutvtck5e	cmxg0z7gr0007c49g36f3g6ir	5ad5da65f7b41031d35d72205ea30bd968311e7e37c383bd84976d1637aadea7	172.23.0.1	node	f	t	2026-12-09 12:59:14.545	2026-12-09 12:59:14.455	2026-12-09 12:59:14.455	2026-12-10 00:59:14.454	\N
cmxg4x7yx000hpl5w011cw25q	cmxg0z7gx0009c49g0r9nsqwp	503fff9a5f131c3495043061ca76788010d43f79ec3f5dd4f9ecff322f83217e	172.23.0.1	node	f	t	2026-12-09 12:59:14.546	2026-12-09 12:59:14.457	2026-12-09 12:59:14.457	2026-12-10 00:59:14.455	\N
cmxg4x9980012pl5wdlfoe0th	cmxg0z7gr0007c49g36f3g6ir	e8c8191624e266ed36c5258521e46154232c2d8333108900fa9d5986e3a9d211	172.23.0.1	node	f	f	\N	2026-12-09 12:59:16.125	2026-12-09 12:59:16.125	2026-12-10 00:59:16.123	\N
cmxg4xa4j001ppl5wff7el7o0	cmxg0zc5100nzc49gzg0l5c08	0ae2a6a3a14c57d831e099ebe7296355594631e11bf0358e06a9fc5adebcf50d	172.23.0.1	node	f	t	\N	2026-12-09 12:59:17.251	2026-12-09 12:59:17.251	2026-12-10 00:59:17.25	\N
cmxg4xtaq0001pl5j4dtcxzgb	cmxg0z7h3000bc49gc5bu0t6r	9aa8ea1cc316268d706d04b61c3dd5e5ec8a701962c8123c2ae49d0ac6d26601	172.23.0.1	node	f	t	\N	2026-12-09 12:59:42.099	2026-12-09 12:59:42.099	2026-12-10 00:59:42.097	\N
cmxg4xtax0003pl5jcs6fshzk	cmxg0z7ga0001c49gb05a8unn	00f108edcdcd3719530146bc7ad0740a2ec00f7385b742e6813bdcefb2a9b84c	172.23.0.1	node	f	t	2026-12-09 12:59:42.237	2026-12-09 12:59:42.106	2026-12-09 12:59:42.106	2026-12-10 00:59:42.104	\N
cmxg4xtf6000bpl5jpjankv5e	cmxg0z9pr00b7c49gdtwhnhli	4524ff1550d984ec102ea8b7bc80d7b4fa4acac47fdae4965b0dc765e0f49d13	172.23.0.1	node	f	t	\N	2026-12-09 12:59:42.258	2026-12-09 12:59:42.258	2026-12-10 00:59:42.256	\N
cmxg4xtgq000fpl5jn9qyfssc	cmxg0z7gr0007c49g36f3g6ir	9586692cd4482ecceb01d4bb4ca1dd9399c73387370e79d9f7e0f5966f75bba1	172.23.0.1	node	f	t	2026-12-09 12:59:42.402	2026-12-09 12:59:42.314	2026-12-09 12:59:42.314	2026-12-10 00:59:42.313	\N
cmxg4xtgv000hpl5jyz69030z	cmxg0z7gn0005c49gp98srwvt	17c97f45d5b746a6f4f79dd0ea9e14e7b805850241bedf0ca29b363e3c166ae0	172.23.0.1	node	f	t	2026-12-09 12:59:42.407	2026-12-09 12:59:42.319	2026-12-09 12:59:42.319	2026-12-10 00:59:42.318	\N
cmxg4xth9000npl5jqtjow56z	cmxg0z7gx0009c49g0r9nsqwp	76fef5517278ffc328bf9b92fc19e7a06d07a4df883397f2a9762105bd076c4b	172.23.0.1	node	f	t	2026-12-09 12:59:42.408	2026-12-09 12:59:42.333	2026-12-09 12:59:42.333	2026-12-10 00:59:42.332	\N
cmxg4xut40012pl5jvp8a9ple	cmxg0z7gr0007c49g36f3g6ir	6562f129a650fb7568a228975905af11e9a843bff40aac0c4bbf648ce1085a0d	172.23.0.1	node	f	f	\N	2026-12-09 12:59:44.057	2026-12-09 12:59:44.057	2026-12-10 00:59:44.056	\N
cmxg4xw4d001ppl5j8nuvbm5t	cmxg0zc5100nzc49gzg0l5c08	e59097a7eacc68f571e775faa7987300d91abb96d53c8017a5b280387de0cfff	172.23.0.1	node	f	t	\N	2026-12-09 12:59:45.757	2026-12-09 12:59:45.757	2026-12-10 00:59:45.756	\N
cmxg4zn130001pl5603jfd34w	cmxg0z7h3000bc49gc5bu0t6r	f0e156b65f354305598512955a2d009c25db54047fa06d89995fbdc14407c539	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-09 13:01:07.284	2026-12-09 13:01:07.284	2026-12-10 01:01:07.283	\N
cmxg52ifk0001pl5walnbe8b1	cmxg0z7h3000bc49gc5bu0t6r	841bf95b846ee69e0f813861da63f020d223adc5e9a83597c2db981a84f463dd	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-09 13:03:21.296	2026-12-09 13:03:21.296	2026-12-10 01:03:21.293	\N
cmxg52wzg0005pl5wucbgfj6h	cmxg0z7h3000bc49gc5bu0t6r	edbb71ad8ae79b0a1e878fc7839a19eb6912da3baca62150cadd3c3869569ebf	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-09 13:03:40.156	2026-12-09 13:03:40.156	2026-12-10 01:03:40.154	\N
cmxg539ss0009pl5wxkqcrxcz	cmxg0z7h3000bc49gc5bu0t6r	dccdd3e8df6dd5f65e0d7059cf2f49bb1e624a47fe68831ee15f87d0fec99538	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-09 13:03:56.764	2026-12-09 13:03:56.764	2026-12-10 01:03:56.763	\N
cmxg53gr2000dpl5w9yym35j0	cmxg0z7ga0001c49gb05a8unn	ad9d1f5556d4c2c7a17b4181eacefa3e5c4a1a40ee02e49b05b971055458a345	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-09 13:04:05.912	2026-12-09 13:04:05.775	2026-12-09 13:04:05.775	2026-12-10 01:04:05.774	\N
cmxg53p4i000jpl5wznjp9pk0	cmxg0z7ga0001c49gb05a8unn	67c6e656012654a7a157426cbc6b8208b39330341352c25d62ecce74b7bda379	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-09 13:04:16.745	2026-12-09 13:04:16.626	2026-12-09 13:04:16.626	2026-12-10 01:04:16.625	\N
cmxg53xe2000ppl5wqirnwga6	cmxg0z7ga0001c49gb05a8unn	20aa56fe8a1463586ccc6dd33b2fb36978063fc53cf25c628ae871d44f32d9e1	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-09 13:04:27.455	2026-12-09 13:04:27.339	2026-12-09 13:04:27.339	2026-12-10 01:04:27.338	\N
cmxg54a5n000vpl5w8mrxpg86	cmxg0z7h3000bc49gc5bu0t6r	88714b254aff7a4d040b6b6ea4cba069914e89b116efdcb357fc39b0903505b5	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-09 13:04:43.883	2026-12-09 13:04:43.883	2026-12-10 01:04:43.882	\N
cmxg54l6g000zpl5w8dao8u8u	cmxg0z7h3000bc49gc5bu0t6r	69db3bc221a387abd6c631ccf307b53299c0cfb2bfc4f8db5d92e6f815cd7485	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-09 13:04:58.168	2026-12-09 13:04:58.168	2026-12-10 01:04:58.167	\N
cmxg5joyg0001pn56hkperb5t	cmxg0z7h3000bc49gc5bu0t6r	c61e29571cf2097fd095f8fe6afd8cb4cc17884d0ce8a2dfc32d2aec3a5b305f	172.23.0.1	node	f	t	\N	2026-12-09 13:16:42.904	2026-12-09 13:16:42.904	2026-12-10 01:16:42.903	\N
cmxg54waa0013pl5wq5lrdub8	cmxg0z7h3000bc49gc5bu0t6r	fccaabdff8e2a0d5dccace0f5207f1480528a659b862b856ac12e130889e4c9b	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-09 13:05:12.563	2026-12-09 13:05:12.563	2026-12-10 01:05:12.562	\N
cmxg552wi0017pl5wvlxm9oo4	cmxg0z7ga0001c49gb05a8unn	42eccb7e24697f47a424e6c8c3ba0ee56565eb90a771e6783520523e4d371431	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-09 13:05:21.236	2026-12-09 13:05:21.138	2026-12-09 13:05:21.138	2026-12-10 01:05:21.137	\N
cmxg55axk001dpl5wscb5xxwi	cmxg0z7ga0001c49gb05a8unn	7ce135b6c24c1f4df1d43b855a76158cd26da5b435d6583860eeeb42d8f6cfe5	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-09 13:05:31.65	2026-12-09 13:05:31.544	2026-12-09 13:05:31.544	2026-12-10 01:05:31.543	\N
cmxg55j7c001jpl5wkof5ssxx	cmxg0z7ga0001c49gb05a8unn	526a9f73a23658ffc124ccbdeba2ee201326ca2f0df862b13a6bfbd3f7c03ceb	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-09 13:05:42.385	2026-12-09 13:05:42.264	2026-12-09 13:05:42.264	2026-12-10 01:05:42.263	\N
cmxg5d29t0005pn66upu0du8r	cmxg0z7h3000bc49gc5bu0t6r	f6427dd0876fcbe031350a2b087286e03374b0dfc8008262f8ee5838370e65fc	172.23.0.1	node	f	t	\N	2026-12-09 13:11:33.569	2026-12-09 13:11:33.569	2026-12-10 01:11:33.568	\N
cmxg5d2am000hpn662se9p89v	cmxg0z9pr00b7c49gdtwhnhli	b9176278e4e2c3750f837b84139bdd2bb686dcc3e25a6d7cb1feddefc441f0fa	172.23.0.1	node	f	t	\N	2026-12-09 13:11:33.598	2026-12-09 13:11:33.598	2026-12-10 01:11:33.597	\N
cmxg5d29c0001pn669ewh9mce	cmxg0z7ga0001c49gb05a8unn	89d344c219f5738d1df5cf7dad7b8bed3d9d4d28d9f1c93ea3b23876fe0a7f39	172.23.0.1	node	f	t	2026-12-09 13:11:33.652	2026-12-09 13:11:33.553	2026-12-09 13:11:33.553	2026-12-10 01:11:33.552	\N
cmxg5d29k0003pn66mixieczb	cmxg0z7gn0005c49gp98srwvt	2ae6cfd93bb35367c46cbccab9ad71f550bd18283d7792b40d64ecc71d73c333	172.23.0.1	node	f	t	2026-12-09 13:11:33.656	2026-12-09 13:11:33.56	2026-12-09 13:11:33.56	2026-12-10 01:11:33.559	\N
cmxg5d2a20009pn66z1r81pdu	cmxg0z7gx0009c49g0r9nsqwp	5b963e94066380a0f81f43e642d5577e166eb8f79493cd78272be8c7fa82aa3b	172.23.0.1	node	f	t	2026-12-09 13:11:33.656	2026-12-09 13:11:33.578	2026-12-09 13:11:33.578	2026-12-10 01:11:33.577	\N
cmxg5d2ao000jpn66nm98aya5	cmxg0z7gr0007c49g36f3g6ir	0752fe675dcfc8400080add650c532128ce69cbcb7047c7802c16ce03a7d838d	172.23.0.1	node	f	t	2026-12-09 13:11:33.657	2026-12-09 13:11:33.6	2026-12-09 13:11:33.6	2026-12-10 01:11:33.599	\N
cmxg5d3250012pn6697fv205g	cmxg0z7gr0007c49g36f3g6ir	4b1e352eeda73514ace86d9ab11a2fb3be05ce264668593f1453a2ff66f8f6e3	172.23.0.1	node	f	f	\N	2026-12-09 13:11:34.589	2026-12-09 13:11:34.589	2026-12-10 01:11:34.588	\N
cmxg5d3mv001ppn664s2beil5	cmxg0zc5100nzc49gzg0l5c08	9b384ee288d7236847fc101509e5de0fda29329d04164adc9e292c8bddef6a5f	172.23.0.1	node	f	t	\N	2026-12-09 13:11:35.336	2026-12-09 13:11:35.336	2026-12-10 01:11:35.335	\N
cmxg5dlcw0001pn56xry67kbc	cmxg0z7h3000bc49gc5bu0t6r	02f0d3ee17192195764c5d5c653a123c3113be4623517a4959314494082a5b74	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-09 13:11:58.304	2026-12-09 13:11:58.304	2026-12-10 01:11:58.303	\N
cmxg5dwmz0005pn56hpn7okdn	cmxg0z7h3000bc49gc5bu0t6r	0d8c47d6d3ad3b5cf6127d2324ac93a2cff660cbc448cd956995a4f1317d55ae	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-09 13:12:12.923	2026-12-09 13:12:12.923	2026-12-10 01:12:12.921	\N
cmxg5e7we0009pn56w8e9q22i	cmxg0z7h3000bc49gc5bu0t6r	2749f2d12190aaa6e022721101c37cdd2c460b36de49aee9f821805b99be5fc4	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-09 13:12:27.518	2026-12-09 13:12:27.518	2026-12-10 01:12:27.517	\N
cmxg5eejm000dpn5637uewa9l	cmxg0z7ga0001c49gb05a8unn	d30918e6ba9b03289fcb2f37e9c868d18f2f7dc32a5078edce11fb2105544721	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-09 13:12:36.337	2026-12-09 13:12:36.13	2026-12-09 13:12:36.13	2026-12-10 01:12:36.129	\N
cmxg5ends000jpn56sw5q5xb7	cmxg0z7ga0001c49gb05a8unn	5015ee221539d84b3c3a933a6091753d6f6befe0bd3dcc9ea39da805c9ca50f7	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-09 13:12:47.685	2026-12-09 13:12:47.584	2026-12-09 13:12:47.584	2026-12-10 01:12:47.583	\N
cmxg5ewaa000ppn56xnl7nrwq	cmxg0z7ga0001c49gb05a8unn	48d569439e24c7b81aab4a3be5a6e63b51e0863b29d544ab93dd91c6a467a966	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-09 13:12:59.237	2026-12-09 13:12:59.122	2026-12-09 13:12:59.122	2026-12-10 01:12:59.121	\N
cmxg5f9ks000vpn560as8bxxa	cmxg0z7h3000bc49gc5bu0t6r	0864f88e0e44b4dbe4936dad848e7f3eb5358bab630643a7df603154138bc6ab	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-09 13:13:16.349	2026-12-09 13:13:16.349	2026-12-10 01:13:16.348	\N
cmxg5fkgz000zpn56s2g8m5bc	cmxg0z7h3000bc49gc5bu0t6r	50f4bcca884ada96335732bd9a8caae5d4b9eabc3393dec591a7b3edad98e894	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-09 13:13:30.467	2026-12-09 13:13:30.467	2026-12-10 01:13:30.466	\N
cmxg5fvgj0013pn56uiq6vynd	cmxg0z7h3000bc49gc5bu0t6r	a5ea177b71c0befcd93a09639a4ff1b0b0b6ef49d711f91b634057242689155a	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-09 13:13:44.707	2026-12-09 13:13:44.707	2026-12-10 01:13:44.706	\N
cmxg5g22m0017pn564j18lw3h	cmxg0z7ga0001c49gb05a8unn	d90814b128fe373ca1cd1e385b7985e419ea74235ec553c00ebd85176f415162	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-09 13:13:53.393	2026-12-09 13:13:53.278	2026-12-09 13:13:53.278	2026-12-10 01:13:53.277	\N
cmxg5gatt001dpn56t1dcgh24	cmxg0z7ga0001c49gb05a8unn	11ca3426966b0964c4ed504c9721274e6c298c3f5fea995348e75351f32870f3	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-09 13:14:04.741	2026-12-09 13:14:04.626	2026-12-09 13:14:04.626	2026-12-10 01:14:04.625	\N
cmxg5gjnl001jpn56savirbh0	cmxg0z7ga0001c49gb05a8unn	1cbad692b9ccf4929003e81ee7cc97c2879a8ad6569a573f1195a5e7f8903fe7	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-09 13:14:16.174	2026-12-09 13:14:16.066	2026-12-09 13:14:16.066	2026-12-10 01:14:16.065	\N
cmxg5jdwy0001pn56dx53efcj	cmxg0z7h3000bc49gc5bu0t6r	05607b40d19b122b8b24559c7f54dd977cb0e0630dead44eb6ae345f2c6c405b	172.23.0.1	node	f	t	\N	2026-12-09 13:16:28.594	2026-12-09 13:16:28.594	2026-12-10 01:16:28.593	\N
cmxg5jdxb0007pn56ancq4dlz	cmxg0z7gn0005c49gp98srwvt	f85ac7264971103e0f630d5fc998d117ded245f52329ddc832ddd239519e49f4	172.23.0.1	node	f	t	2026-12-09 13:16:28.674	2026-12-09 13:16:28.607	2026-12-09 13:16:28.607	2026-12-10 01:16:28.606	\N
cmxg5jdx50003pn56q61wo3q5	cmxg0z7ga0001c49gb05a8unn	c2d7632c8042a7d3dbbf05c8035a2779f0cfaf24cd5bdca7760f202da78179f0	172.23.0.1	node	f	t	2026-12-09 13:16:28.678	2026-12-09 13:16:28.602	2026-12-09 13:16:28.602	2026-12-10 01:16:28.601	\N
cmxg5jdzp000npn56wzt5pwao	cmxg0z9pr00b7c49gdtwhnhli	96589a72b1379f46b58fc1218c7dcf8d3ab95aea36c3c8daf4256e47b8bf8fdc	172.23.0.1	node	f	t	\N	2026-12-09 13:16:28.694	2026-12-09 13:16:28.694	2026-12-10 01:16:28.693	\N
cmxg5jdxw000dpn5678spg3ja	cmxg0z7gr0007c49g36f3g6ir	fd429c123285039506836ef3aed90dc7f3c15f70a1dc0fca7e7e3af5c3a573a5	172.23.0.1	node	f	t	2026-12-09 13:16:28.679	2026-12-09 13:16:28.628	2026-12-09 13:16:28.628	2026-12-10 01:16:28.627	\N
cmxg5jdz3000hpn56c71szlqc	cmxg0z7gx0009c49g0r9nsqwp	768019340e6740929d18e617b216e60524a74fc286b31522e1dfeb4524895a0f	172.23.0.1	node	f	t	2026-12-09 13:16:28.706	2026-12-09 13:16:28.671	2026-12-09 13:16:28.671	2026-12-10 01:16:28.67	\N
cmxg5jerb0012pn56qygg30il	cmxg0z7gr0007c49g36f3g6ir	16ac48bf419773bb954a60b1a25794717d7a3103e9145540de548763097a2219	172.23.0.1	node	f	f	\N	2026-12-09 13:16:29.687	2026-12-09 13:16:29.687	2026-12-10 01:16:29.687	\N
cmxg5jfbm001ppn56zwwahtpp	cmxg0zc5100nzc49gzg0l5c08	43a5fe86236904317fef46b707b45da02914f31b74f2cfaaa18c6178f8454b16	172.23.0.1	node	f	t	\N	2026-12-09 13:16:30.418	2026-12-09 13:16:30.418	2026-12-10 01:16:30.418	\N
cmxg5joyg0003pn56tvmisihn	cmxg0z7ga0001c49gb05a8unn	dc9149c8a1ed8db9b66d340dd22f418d1319d845abb0327b598db1fb410b416c	172.23.0.1	node	f	t	2026-12-09 13:16:43	2026-12-09 13:16:42.904	2026-12-09 13:16:42.904	2026-12-10 01:16:42.903	\N
cmxg5jp1p000jpn56jlrluj0g	cmxg0z9pr00b7c49gdtwhnhli	7ae64cd438d8a7a862b242f5bd48b0541196c661760f6c4dda87c60682f951a0	172.23.0.1	node	f	t	\N	2026-12-09 13:16:43.021	2026-12-09 13:16:43.021	2026-12-10 01:16:43.02	\N
cmxg5jp0m000bpn56wb66w55f	cmxg0z7gn0005c49gp98srwvt	d489dd2ff8ba4f069829e3c533029a995eeee376bf0cd199b1bf468d370031cb	172.23.0.1	node	f	t	2026-12-09 13:16:43.025	2026-12-09 13:16:42.983	2026-12-09 13:16:42.983	2026-12-10 01:16:42.982	\N
cmxg5jp0k0009pn561ycgny1f	cmxg0z7gr0007c49g36f3g6ir	b52fbf7f8205ca571648ef00d5e55424459f2ce1d244229714668949c150733d	172.23.0.1	node	f	t	2026-12-09 13:16:43.039	2026-12-09 13:16:42.981	2026-12-09 13:16:42.981	2026-12-10 01:16:42.98	\N
cmxg5jp1l000hpn56emxndkqm	cmxg0z7gx0009c49g0r9nsqwp	6cdb27e8c4c29846c8ac6080c0d9c1386a5bc405011c2038facfc8190f07bb26	172.23.0.1	node	f	t	2026-12-09 13:16:43.047	2026-12-09 13:16:43.017	2026-12-09 13:16:43.017	2026-12-10 01:16:43.017	\N
cmxg5jppd0012pn56aeur9d7t	cmxg0z7gr0007c49g36f3g6ir	44550bd248e06643f8d84f4130b8832d42953471fcdeb7cdf2ad37506550dd34	172.23.0.1	node	f	f	\N	2026-12-09 13:16:43.873	2026-12-09 13:16:43.873	2026-12-10 01:16:43.872	\N
cmxg5jq97001ppn569qfsrrvx	cmxg0zc5100nzc49gzg0l5c08	4b80334103cd3f45c811319461e1a17b40b9f18fb659bbeee7bdcbee06565934	172.23.0.1	node	f	t	\N	2026-12-09 13:16:44.587	2026-12-09 13:16:44.587	2026-12-10 01:16:44.586	\N
cmxgm9cn60001o069m4yhdq30	cmxg0z7gn0005c49gp98srwvt	3cf8f36250b6bb039b08c3d24d22d5429668e669f1c0f09dc11a4ce5201a5b62	172.23.0.1	node	f	t	2026-12-09 21:04:34.225	2026-12-09 21:04:33.858	2026-12-09 21:04:33.858	2026-12-10 09:04:33.843	\N
cmxgm9cxn000bo069mukmgq9l	cmxg0z9pr00b7c49gdtwhnhli	a3fc129741d48373707d8a5a66891aac238eeb64dd2e81eaa2e39e7b1e4611af	172.23.0.1	node	f	t	\N	2026-12-09 21:04:34.235	2026-12-09 21:04:34.235	2026-12-10 09:04:34.232	\N
cmxgm9cou0003o0698o1a7x5k	cmxg0z7gx0009c49g0r9nsqwp	c2cc8fb0eb9ae19da3359857c31b7662b067168dd7814cdf074b1926f3578fe8	172.23.0.1	node	f	t	2026-12-09 21:04:34.25	2026-12-09 21:04:33.919	2026-12-09 21:04:33.919	2026-12-10 09:04:33.917	\N
cmxg5r5fk003gpn56l7240mry	cmxg0z7h3000bc49gc5bu0t6r	6737df18d2ecd932edf337ee25a66e9982362be9cdd1ee0560ec7d5403b2e2a8	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	f	t	\N	2026-12-09 13:22:30.847	2026-12-09 13:27:37.564	2026-12-10 01:22:30.845	2026-12-09 13:28:01.457
cmxg5ycli003mpn56x0411uay	cmxg0z7h3000bc49gc5bu0t6r	ea355534fae0952e165375cff1539ef66a179ac55be42317e1545dfd79dc1c65	172.23.0.1	Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1	f	t	\N	2026-12-09 13:28:06.726	2026-12-09 13:28:06.726	2026-12-10 01:28:06.725	2026-12-09 13:28:10.228
cmxgm6zmr0005o06wdr0eb2mx	cmxg0z7h3000bc49gc5bu0t6r	ff555905d7aef90f4bc5b9d0f2cb579e91cfd5e3a74fef0433014f71e25101ef	172.23.0.1	node	f	t	\N	2026-12-09 21:02:43.683	2026-12-09 21:02:43.683	2026-12-10 09:02:43.682	\N
cmxgm6zi70001o06wnk9www1j	cmxg0z7gn0005c49gp98srwvt	61ddd7c62ea6b0dcedb15913ab0a2265c23d11c3ff15f8506afdba6177efb932	172.23.0.1	node	f	t	2026-12-09 21:02:43.711	2026-12-09 21:02:43.519	2026-12-09 21:02:43.519	2026-12-10 09:02:43.518	\N
cmxgm6zoz000no06woe1ygn3s	cmxg0z9pr00b7c49gdtwhnhli	a2e538d95e7ae97cf57dba3460d770c887d5222013294649a1136be72d87c211	172.23.0.1	node	f	t	\N	2026-12-09 21:02:43.764	2026-12-09 21:02:43.764	2026-12-10 09:02:43.762	\N
cmxgm6zmz0007o06w7z0qkmc9	cmxg0z7ga0001c49gb05a8unn	717171e96636d5bf869a76d25538f8c54108e6fdf5dd5d29fe12784303e5f4a9	172.23.0.1	node	f	t	2026-12-09 21:02:43.823	2026-12-09 21:02:43.691	2026-12-09 21:02:43.691	2026-12-10 09:02:43.689	\N
cmxgm6zo8000fo06wcj1qcqgn	cmxg0z7gx0009c49g0r9nsqwp	f4538186a58ec9f44adcc56a29d01800f31c694bcf77ead2de05c936c17f1c7e	172.23.0.1	node	f	t	2026-12-09 21:02:43.834	2026-12-09 21:02:43.736	2026-12-09 21:02:43.736	2026-12-10 09:02:43.735	\N
cmxgm6zoa000ho06wmhg5kzo8	cmxg0z7gr0007c49g36f3g6ir	b561c7713118dcb4c6e25a890d23a0e195081268fbba5e573135535f524679f6	172.23.0.1	node	f	t	2026-12-09 21:02:43.835	2026-12-09 21:02:43.738	2026-12-09 21:02:43.738	2026-12-10 09:02:43.736	\N
cmxgm71do0012o06wapog72he	cmxg0z7gr0007c49g36f3g6ir	e18590007aaf351c77edff616fef63da2d8c675f425c422671a631a9aed078e3	172.23.0.1	node	f	f	\N	2026-12-09 21:02:45.948	2026-12-09 21:02:45.948	2026-12-10 09:02:45.947	\N
cmxgm72ld001po06wp5gj85l5	cmxg0zc5100nzc49gzg0l5c08	812f78123f93582252dca284d7349453e4c40621bdd69e3ab22363d18cdf11b9	172.23.0.1	node	f	t	\N	2026-12-09 21:02:47.521	2026-12-09 21:02:47.521	2026-12-10 09:02:47.52	\N
cmxgm9cw10009o069ntm3q39q	cmxg0z7ga0001c49gb05a8unn	a8ab0e51a8e2deead5b06f5ff9d390e3a5f7e8f3d9ed876fe61056f87c1819f3	172.23.0.1	node	f	t	2026-12-09 21:04:34.494	2026-12-09 21:04:34.177	2026-12-09 21:04:34.177	2026-12-10 09:04:34.175	\N
cmxgm9czk000lo069cwb42vsc	cmxg0z7gr0007c49g36f3g6ir	974e0ac8296faddbdea944c1cab2def4c7f750444d4720d9e9bef83fe75e3cad	172.23.0.1	node	f	t	2026-12-09 21:04:34.497	2026-12-09 21:04:34.304	2026-12-09 21:04:34.304	2026-12-10 09:04:34.291	\N
cmxgm9emw0012o069spwtf14f	cmxg0z7gr0007c49g36f3g6ir	bb5e0244cbf23576b0afec31cd70def2c6d88cc03e183fbab310db80dc3bb8c1	172.23.0.1	node	f	f	\N	2026-12-09 21:04:36.44	2026-12-09 21:04:36.44	2026-12-10 09:04:36.439	\N
cmxgm9jbl001po069r3dsexsq	cmxg0zc5100nzc49gzg0l5c08	26a9b2487e5c797a8a19fa0c8f5eb2536c271bc455621abceedbd7d696d6ee30	172.23.0.1	node	f	t	\N	2026-12-09 21:04:42.514	2026-12-09 21:04:42.514	2026-12-10 09:04:42.512	\N
cmxgm9d1p000po069lpo8dkh1	cmxg0z7h3000bc49gc5bu0t6r	7161f1e5a7ba2e7a2e6f0edffbb69cff8168b8f87eb34f42608cea74148ecaa9	172.23.0.1	node	f	t	\N	2026-12-09 21:04:34.381	2026-12-09 21:05:35.195	2026-12-10 09:04:34.369	\N
cmxhyqpq90001qc6lc4bn06ur	cmxg0z9pr00b7c49gdtwhnhli	654b2f972e4ad973897c09fd9f053e5c6740a2d354a63e621811d351abd0051d	172.23.0.1	node	f	t	\N	2026-12-10 19:41:45.537	2026-12-10 19:41:45.537	2026-12-11 07:41:45.536	\N
cmxhyqpra0007qc6l06lkkb52	cmxg0z7gr0007c49g36f3g6ir	ebcc8ddc9617376f2c554ead4aa872e3d893a6d4a4b3421da02a14af09eb0479	172.23.0.1	node	f	t	2026-12-10 19:41:45.668	2026-12-10 19:41:45.575	2026-12-10 19:41:45.575	2026-12-11 07:41:45.574	\N
cmxhyqprx000dqc6l6ned67ef	cmxg0z7gn0005c49gp98srwvt	6989c34aba49ae15098b83d1f8b646c00571f86a047fe70b67b7dc637798b464	172.23.0.1	node	f	t	2026-12-10 19:41:45.671	2026-12-10 19:41:45.597	2026-12-10 19:46:33.059	2026-12-11 07:41:45.596	\N
cmxhzibn00034qc6lokj2pmar	cmxg0z7ga0001c49gb05a8unn	258d1b1d073c9095d5c48e312f46816d7c6e6e6cc4eb591a1ee2a98c2a03f0e7	172.23.0.1	node	f	t	2026-12-10 20:03:13.712	2026-12-10 20:03:13.644	2026-12-10 20:03:13.644	2026-12-11 08:03:13.643	\N
cmxhyqqt10012qc6ljksp6b4o	cmxg0z7gr0007c49g36f3g6ir	bdb1eaeba35a832cde1f1bd56c14983a8ba8b5ba3cf7c30db84416c28185a38a	172.23.0.1	node	f	f	\N	2026-12-10 19:41:46.933	2026-12-10 19:41:46.933	2026-12-11 07:41:46.932	\N
cmxhyqrj7001pqc6lvb2k39c7	cmxg0zc5100nzc49gzg0l5c08	c5f4fd7226d2e2e2380ab54455be6d654e9d772a61169e90795f9e65667e19c1	172.23.0.1	node	f	t	\N	2026-12-10 19:41:47.875	2026-12-10 19:41:47.875	2026-12-11 07:41:47.874	\N
cmxhyqpqu0005qc6l3ynf1kzf	cmxg0z7ga0001c49gb05a8unn	6b3219d5ff7636813a41ae6d02b7b92b272d82bacc51652ee0c837bcf69d15d3	172.23.0.1	node	f	t	2026-12-10 19:41:45.67	2026-12-10 19:41:45.558	2026-12-10 19:46:25.001	2026-12-11 07:41:45.557	\N
cmxhzicd3003fqc6lieo696hg	cmxg0z7h3000bc49gc5bu0t6r	d82a98d3d550b15e0b0a884776faf340cc58c86b2b4ca6ac962f1d4110b5f9ca	172.23.0.1	node	f	t	\N	2026-12-10 20:03:14.583	2026-12-10 20:03:14.583	2026-12-11 08:03:14.582	\N
cmxhyqptt000lqc6l6gvku9p4	cmxg0z7gx0009c49g0r9nsqwp	2843dd5a4a8fdc6b178eb83b0acf14c3b58ac7d9e75457cce5fed90f84054043	172.23.0.1	node	f	t	2026-12-10 19:41:45.767	2026-12-10 19:41:45.665	2026-12-10 19:47:07.848	2026-12-11 07:41:45.664	\N
cmxhyqps9000fqc6lercukbrt	cmxg0z7h3000bc49gc5bu0t6r	d35d661321e113301eab854d48abe6a5965f26678debb5c373ed0bc9852bb4a0	172.23.0.1	node	f	t	\N	2026-12-10 19:41:45.609	2026-12-10 19:50:50.627	2026-12-11 07:41:45.608	\N
cmxhzib6s002tqc6lej80bm5f	cmxg0z7h3000bc49gc5bu0t6r	3aceb4bcd2c9dde3ca041cb6ccf6d3fe16b3ba5b66c7c91d2d444c669f5d40e8	172.23.0.1	node	f	t	\N	2026-12-10 20:03:13.057	2026-12-10 20:03:13.057	2026-12-11 08:03:13.055	\N
cmxhzicy0003vqc6ljlq1gde4	cmxg0z7h3000bc49gc5bu0t6r	9a03283078bcbb3976e36103c876a04fadc03b20a064f2cf4b657c4330c7ec2c	172.23.0.1	node	f	t	\N	2026-12-10 20:03:15.336	2026-12-10 20:03:15.336	2026-12-11 08:03:15.335	\N
cmxhzidnf003zqc6lvk1qlkbf	cmxg0z7ga0001c49gb05a8unn	ed8615d9442fe82f28612e6efdbadb4569eec29773b9e6e899909a99897baca3	172.23.0.1	node	f	t	2026-12-10 20:03:16.284	2026-12-10 20:03:16.252	2026-12-10 20:03:16.252	2026-12-11 08:03:16.251	\N
cmxhzidwf0045qc6lfy21vwgb	cmxg0z9pr00b7c49gdtwhnhli	2784562b5ede0c45656c3d72cb456b5c6a1dd2ecb1fd4702a9b09daed42cfc24	172.23.0.1	node	f	t	\N	2026-12-10 20:03:16.576	2026-12-10 20:03:16.576	2026-12-11 08:03:16.575	\N
cmxhziejd004cqc6l2tal1hjd	cmxg0z7h3000bc49gc5bu0t6r	114a80bb2fb18ae44b13078a8de5360e4ae8cedba80d5c61b4cfeedeef3950ec	172.23.0.1	node	f	t	\N	2026-12-10 20:03:17.401	2026-12-10 20:03:17.401	2026-12-11 08:03:17.4	\N
cmxhziezk004jqc6l3k6jvkyo	cmxg0z7h3000bc49gc5bu0t6r	3b49b20953db8cece08327f5f15434d2df8438b8a79f0f467e1ea303e7c5cc1d	172.23.0.1	node	f	t	\N	2026-12-10 20:03:17.984	2026-12-10 20:03:17.984	2026-12-11 08:03:17.983	\N
cmxhzjy0i0001qc5j8qpstyic	cmxg0z7h3000bc49gc5bu0t6r	2ba2c5cd28a188dc20675bb94c6dc71bf24cacd2ad7796d55f3900be6dee3359	172.23.0.1	node	f	t	\N	2026-12-10 20:04:29.298	2026-12-10 20:04:29.298	2026-12-11 08:04:29.297	\N
cmxhzjy9p000cqc5j3bet7iwx	cmxg0z7ga0001c49gb05a8unn	48fe6fbdde36fea0b0413920e133e98c68b98253889485919a3bd511b2f2d2b5	172.23.0.1	node	f	t	2026-12-10 20:04:29.669	2026-12-10 20:04:29.63	2026-12-10 20:04:29.63	2026-12-11 08:04:29.629	\N
cmxhzjytp000nqc5jurvydsed	cmxg0z7h3000bc49gc5bu0t6r	c9212fd97e060d1cc3a142460645bd4e584314b73769aaeae80422315fcebeed	172.23.0.1	node	f	t	\N	2026-12-10 20:04:30.349	2026-12-10 20:04:30.349	2026-12-11 08:04:30.349	\N
cmxhzjz5b0013qc5jwsb5rnma	cmxg0z7h3000bc49gc5bu0t6r	86c1d922a0ce1b38e36e5702f2c17da3d752869f10b655750af876ec1352f264	172.23.0.1	node	f	t	\N	2026-12-10 20:04:30.767	2026-12-10 20:04:30.767	2026-12-11 08:04:30.766	\N
cmxhzjzfy0017qc5jonpulnnz	cmxg0z7ga0001c49gb05a8unn	8a12bb08bf3d8da178350a649c76127f63eda224882f0ff7dead2242ce49432a	172.23.0.1	node	f	t	2026-12-10 20:04:31.177	2026-12-10 20:04:31.15	2026-12-10 20:04:31.15	2026-12-11 08:04:31.149	\N
cmxhzjziy001dqc5jj7tl8l13	cmxg0z9pr00b7c49gdtwhnhli	3436b2fd9d30d160d9b324f640e9e3e2195c42945353d7d530d61585daed63c5	172.23.0.1	node	f	t	\N	2026-12-10 20:04:31.259	2026-12-10 20:04:31.259	2026-12-11 08:04:31.258	\N
cmxhzjzyd001kqc5jdvnwzjme	cmxg0z7h3000bc49gc5bu0t6r	8df20610b86b9c9ec3a637dec9569e61172f11f05c468fbe8507854a29cc6692	172.23.0.1	node	f	t	\N	2026-12-10 20:04:31.813	2026-12-10 20:04:31.813	2026-12-11 08:04:31.812	\N
cmxhzk0bv001rqc5jorb5teb2	cmxg0z7h3000bc49gc5bu0t6r	0ce9b99599dabe4300ba8d0a31481142180a9137258e3820260b0f6ea1a458c5	172.23.0.1	node	f	t	\N	2026-12-10 20:04:32.299	2026-12-10 20:04:32.299	2026-12-11 08:04:32.298	\N
cmxhzk11x002hqc5j269qpaiu	cmxg0z7h3000bc49gc5bu0t6r	47f68b2af5e2d993c32aee5658d4a01f62c313df80f6d6d16b0b9af3fc056a82	172.23.0.1	node	f	t	\N	2026-12-10 20:04:33.237	2026-12-10 20:04:33.237	2026-12-11 08:04:33.235	\N
cmxhzk126002lqc5j90fxh8gw	cmxg0z9pr00b7c49gdtwhnhli	7d7fbe7278493a0d1d31a555285fa718c184c24e8578008fa431532cb081a035	172.23.0.1	node	f	t	\N	2026-12-10 20:04:33.245	2026-12-10 20:04:33.245	2026-12-11 08:04:33.244	\N
cmxhzk1190027qc5jj00k2j9j	cmxg0z7gn0005c49gp98srwvt	ae94530b092e750d98b3ae4c6609ca5f56a0917164bc12704bb69771fb78297b	172.23.0.1	node	f	t	2026-12-10 20:04:33.275	2026-12-10 20:04:33.213	2026-12-10 20:04:33.213	2026-12-11 08:04:33.212	\N
cmxhzk10x0025qc5jpahs4d1i	cmxg0z7ga0001c49gb05a8unn	6f5a614b67b7a86156a5756d5f615b0890478cd105440d733f12e23633426972	172.23.0.1	node	f	t	2026-12-10 20:04:33.298	2026-12-10 20:04:33.202	2026-12-10 20:04:33.202	2026-12-11 08:04:33.2	\N
cmxhzk124002jqc5jgfk01j0n	cmxg0z7gx0009c49g0r9nsqwp	0ebadf6ce3d3526c28a7ad476bc5971a9ea6284956bde3634f486dc6fa1d151d	172.23.0.1	node	f	t	2026-12-10 20:04:33.299	2026-12-10 20:04:33.244	2026-12-10 20:04:33.244	2026-12-11 08:04:33.243	\N
cmxhzk11a0029qc5jtt7ryr0l	cmxg0z7gr0007c49g36f3g6ir	e0ffd94cb16d8221449d21f72ceb8fd8bb14079e8384b225205af24148ac09e2	172.23.0.1	node	f	t	2026-12-10 20:04:33.3	2026-12-10 20:04:33.214	2026-12-10 20:04:33.214	2026-12-11 08:04:33.213	\N
cmxhzk1s10036qc5jcqee130a	cmxg0z7gr0007c49g36f3g6ir	84d7d6279323a9947f48e2b13ad1cbba728a1433fc8fd770211098aeb0d8a4d4	172.23.0.1	node	f	f	\N	2026-12-10 20:04:34.178	2026-12-10 20:04:34.178	2026-12-11 08:04:34.177	\N
cmxhzk2cb003tqc5j6uair3q6	cmxg0zc5100nzc49gzg0l5c08	bf1beceba4203f6bc0d3fac397cb9363aa4fdef2aeaea880044539b0681ee497	172.23.0.1	node	f	t	\N	2026-12-10 20:04:34.907	2026-12-10 20:04:34.907	2026-12-11 08:04:34.906	\N
cmxhzm0ux0001qc56u4ihn74y	cmxg0z7h3000bc49gc5bu0t6r	e37afefc30a6098fb9c648fed7fc028bf691744cc732e5cb35dc02dfb4280727	172.23.0.1	node	f	t	\N	2026-12-10 20:06:06.298	2026-12-10 20:06:06.298	2026-12-11 08:06:06.297	\N
cmxhzm138000cqc56aw2s2z0a	cmxg0z7ga0001c49gb05a8unn	49e9600d9761592c3856974072a3b593c3151c87464090e84a64d461f260d61b	172.23.0.1	node	f	t	2026-12-10 20:06:06.639	2026-12-10 20:06:06.596	2026-12-10 20:06:06.596	2026-12-11 08:06:06.595	\N
cmxhzm1mr000nqc56tma1akwi	cmxg0z7h3000bc49gc5bu0t6r	49f0b936f978a67e1b737c9c3d573ae8e74fec7d0ff2c2ca062dabbeb813fda3	172.23.0.1	node	f	t	\N	2026-12-10 20:06:07.299	2026-12-10 20:06:07.299	2026-12-11 08:06:07.298	\N
cmxhzm1w40013qc56uj2hfiap	cmxg0z7h3000bc49gc5bu0t6r	276c9ff28abb71d4f8c82252b4f0f54fc32699906e36fdd7810d3e0472edf6b3	172.23.0.1	node	f	t	\N	2026-12-10 20:06:07.637	2026-12-10 20:06:07.637	2026-12-11 08:06:07.635	\N
cmxhzm20l0017qc56osnjohyv	cmxg0z7ga0001c49gb05a8unn	d124f9c303596340d51e597cab51ce721de6d976953ffd301db21d76ddc6fa0d	172.23.0.1	node	f	t	2026-12-10 20:06:07.865	2026-12-10 20:06:07.797	2026-12-10 20:06:07.797	2026-12-11 08:06:07.796	\N
cmxhzm24l001dqc56igdmnwv2	cmxg0z9pr00b7c49gdtwhnhli	01588224befcfbd2ec396d79925beb8c8735338152d8d6fc969b038861247100	172.23.0.1	node	f	t	\N	2026-12-10 20:06:07.941	2026-12-10 20:06:07.941	2026-12-11 08:06:07.94	\N
cmxhzm2gw001kqc56lkfxzag1	cmxg0z7h3000bc49gc5bu0t6r	34a0913e4ddcd94ac8f0d4d63d74df20fa31344976dc8c4bff4ce0711674a49f	172.23.0.1	node	f	t	\N	2026-12-10 20:06:08.384	2026-12-10 20:06:08.384	2026-12-11 08:06:08.383	\N
cmxhzm2w6001rqc56zypbcpgm	cmxg0z7h3000bc49gc5bu0t6r	a78d5c3bb299f3dd58331f4eaa1105e0fed60c21fb30454f54740217cd6e802c	172.23.0.1	node	f	t	\N	2026-12-10 20:06:08.935	2026-12-10 20:06:08.935	2026-12-11 08:06:08.934	\N
cmxhzm3o70029qc56aj5pb075	cmxg0z7h3000bc49gc5bu0t6r	4af17888f2e77b3ae965f18103455d09bbf63e0525e7ee6f71179b8d6a7d7cc8	172.23.0.1	node	f	t	\N	2026-12-10 20:06:09.944	2026-12-10 20:06:09.944	2026-12-11 08:06:09.943	\N
cmxhzm3py002pqc56ruonz6fh	cmxg0z9pr00b7c49gdtwhnhli	05198517d7f746a87668a2bb432821ec8a49bda4b02817087a29e9e62f28114b	172.23.0.1	node	f	t	\N	2026-12-10 20:06:10.006	2026-12-10 20:06:10.006	2026-12-11 08:06:10.005	\N
cmxhzm3nn0025qc56pqcb36uh	cmxg0z7ga0001c49gb05a8unn	4d6849f691351460bfd6ace79402b878762036be09e2b983a74ba520379bae84	172.23.0.1	node	f	t	2026-12-10 20:06:10.002	2026-12-10 20:06:09.923	2026-12-10 20:06:09.923	2026-12-11 08:06:09.922	\N
cmxhzm3o9002bqc56m96glsy4	cmxg0z7gn0005c49gp98srwvt	d54afc1c0b7255a63ea99a27ded10f118419a3fd2d0ed7a82c4ec7ee29e0c333	172.23.0.1	node	f	t	2026-12-10 20:06:10.004	2026-12-10 20:06:09.945	2026-12-10 20:06:09.945	2026-12-11 08:06:09.943	\N
cmxhzm3pi002hqc56lxtl0acr	cmxg0z7gr0007c49g36f3g6ir	298b912e68ce9eaba2893cc5916448b379cff222f629ae735c01df82186a7103	172.23.0.1	node	f	t	2026-12-10 20:06:10.05	2026-12-10 20:06:09.99	2026-12-10 20:06:09.99	2026-12-11 08:06:09.989	\N
cmxhzm3pm002jqc56c9adpo23	cmxg0z7gx0009c49g0r9nsqwp	d1aeb99fc785d4b499b401a290dfa8fd8e988915ac808604c5af7dce150c3949	172.23.0.1	node	f	t	2026-12-10 20:06:10.06	2026-12-10 20:06:09.993	2026-12-10 20:06:09.993	2026-12-11 08:06:09.992	\N
cmxhzm4h20036qc56y6snebhg	cmxg0z7gr0007c49g36f3g6ir	79c86e7bdc4fe37a50ce8e80e0872e54265549e67534084a808af383b532ba2f	172.23.0.1	node	f	f	\N	2026-12-10 20:06:10.982	2026-12-10 20:06:10.982	2026-12-11 08:06:10.982	\N
cmxhzm50f003tqc56eym1w5jp	cmxg0zc5100nzc49gzg0l5c08	1ec0bf6779bae89efe8b9efb2761991d2962d644c77a03e4abdc0b0ac48cd8cf	172.23.0.1	node	f	t	\N	2026-12-10 20:06:11.679	2026-12-10 20:06:11.679	2026-12-11 08:06:11.678	\N
cmxhznn8a0001qc566yq6nx2l	cmxg0z7h3000bc49gc5bu0t6r	c69dd87367f9dde28167028020589017d414c1d569f125c6f59391427486ac59	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-10 20:07:21.946	2026-12-10 20:07:21.946	2026-12-11 08:07:21.945	\N
cmxhznyin0005qc56f73swfz2	cmxg0z7h3000bc49gc5bu0t6r	cffc90295b806f00242cc5a20252de11319c218133a82ceed60cec02eccbb872	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-10 20:07:36.575	2026-12-10 20:07:36.575	2026-12-11 08:07:36.574	\N
cmxhzoa1b0009qc568wvzpaqp	cmxg0z7h3000bc49gc5bu0t6r	b1550f6c0a1600a83f5c91174ca0a0e8fcfae5199ad8cfbaeb5960cb06bff095	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-10 20:07:51.503	2026-12-10 20:07:51.503	2026-12-11 08:07:51.502	\N
cmxhzogig000dqc5635z8788f	cmxg0z7ga0001c49gb05a8unn	3a2815cdafd7b024dff061aca66ffd4b1dc0d988462a50b56286640c3f279c7b	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-10 20:08:00.43	2026-12-10 20:07:59.897	2026-12-10 20:07:59.897	2026-12-11 08:07:59.896	\N
cmxhzpdjz000vqc56unaw6oit	cmxg0z7h3000bc49gc5bu0t6r	2549633705320a86efc44ffcaf7d0e455899e8a6bc150a27deaeaf3d9828f4d5	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-10 20:08:42.719	2026-12-10 20:08:42.719	2026-12-11 08:08:42.718	\N
cmxhzopqy000jqc566850f5jt	cmxg0z7ga0001c49gb05a8unn	bbb81320d1fe31efec156278cd8c47b255cdf6955bcb27d0c61864c2ecf66ad3	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-10 20:08:11.964	2026-12-10 20:08:11.866	2026-12-10 20:08:11.866	2026-12-11 08:08:11.866	\N
cmxhzoz8j000pqc56fc9v0tz3	cmxg0z7ga0001c49gb05a8unn	7436002ca8d00162e08878408dbc06d1fa40ed87cf30a183838ee93e602ecfd5	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-10 20:08:24.697	2026-12-10 20:08:24.163	2026-12-10 20:08:24.163	2026-12-11 08:08:24.162	\N
cmxhzpocu000zqc56i91a4yc2	cmxg0z7h3000bc49gc5bu0t6r	2d1069b6c9f66df48f423b181c436c8b3a1f35ff28244aa866a49fafd19e686e	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-10 20:08:56.719	2026-12-10 20:08:56.719	2026-12-11 08:08:56.718	\N
cmxhzpzwt0013qc56atq9w3yc	cmxg0z7h3000bc49gc5bu0t6r	d6990fa69a1e72a4bd0422cc59e222d1acbed0a9fe4d247554ed42cf968f4aac	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	\N	2026-12-10 20:09:11.694	2026-12-10 20:09:11.694	2026-12-11 08:09:11.693	\N
cmxhzqokx001jqc56lmo9k25q	cmxg0z7ga0001c49gb05a8unn	c66102ca7b0116130fb8075a8ae1b189de45a27ef7e18446ac95122b47bcde31	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-10 20:09:43.777	2026-12-10 20:09:43.666	2026-12-10 20:09:43.666	2026-12-11 08:09:43.665	\N
cmxhzq6q60017qc56xip1bob7	cmxg0z7ga0001c49gb05a8unn	4213c735c09ac0f18921ea35ecb1e81af2ec8200bc8aa11848d9206eb4755eef	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-10 20:09:20.675	2026-12-10 20:09:20.526	2026-12-10 20:09:20.526	2026-12-11 08:09:20.525	\N
cmxhzqflu001dqc56r7yyvqdb	cmxg0z7ga0001c49gb05a8unn	f98526d563ca809ac313e9f06dc6e25adaabef7c67864a7fb58bfe4e93285a7c	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	f	t	2026-12-10 20:09:32.127	2026-12-10 20:09:32.034	2026-12-10 20:09:32.034	2026-12-11 08:09:32.033	\N
\.


--
-- Data for Name: MediaAsset; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."MediaAsset" (id, "storageKey", "originalName", "mimeType", size, "uploadedById", "createdAt") FROM stdin;
\.


--
-- Data for Name: Notification; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."Notification" (id, "userId", type, "titleAr", "titleEn", "bodyAr", "bodyEn", "readAt", "createdAt") FROM stdin;
cmxg4rfrf001gpl652cz0d5ea	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-09 12:54:44.619
cmxg4sci5005upl65548055fh	cmxg4scb3005ipl65sdfgrs61	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-LZHQJDL	+100.00 USD — reference TX-20261209-LZHQJDL	\N	2026-12-09 12:55:27.053
cmxg4tfh1001ypl5jcud5t95z	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-OBNU1NL	+6000.12 USD — reference TX-20261209-OBNU1NL	\N	2026-12-09 12:56:17.557
cmxg4v4e00024pl5jtzfeloc7	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261209-Y0JNMUX	+25.00 USD — reference TX-20261209-Y0JNMUX	\N	2026-12-09 12:57:36.504
cmxg4v75i002qpl5jrbhsvz2z	cmxg4v6yk002epl5jtihlvgxf	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-SF6YRXY	+100.00 USD — reference TX-20261209-SF6YRXY	\N	2026-12-09 12:57:40.086
cmxg4wh14002cpl5jluwwt8c9	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261209-G8HHP0O	−25.00 USD — reference RV-20261209-G8HHP0O	\N	2026-12-09 12:58:39.544
cmxg4wnsl0032pl5j4tpq6xlw	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-XLRLEEY	Request DR-20261209-XLRLEEY	\N	2026-12-09 12:58:48.309
cmxg4wnul0037pl5jg5wpsg2p	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-XLRLEEY	Request DR-20261209-XLRLEEY	\N	2026-12-09 12:58:48.381
cmxg4wny7003dpl5ju45pm5j1	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+300.00 USD — المرجع TX-20261209-OLLXWXY	+300.00 USD — reference TX-20261209-OLLXWXY	\N	2026-12-09 12:58:48.512
cmxg4wnyy003hpl5jaezy6y03	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم تنفيذ الإيداع	Deposit completed	الطلب DR-20261209-XLRLEEY مكتمل.	Request DR-20261209-XLRLEEY is completed.	\N	2026-12-09 12:58:48.538
cmxg5d3ax001ipn66gaj5hk29	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-09 13:11:34.905
cmxg5d435001ypn66xm4hqix0	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-R0WCHRT	+6000.12 USD — reference TX-20261209-R0WCHRT	\N	2026-12-09 13:11:35.921
cmxg5jhnn002ipn560klg3lnl	cmxg5d6ca002epn66wojh5jmv	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-U2EPPXW	+100.00 USD — reference TX-20261209-U2EPPXW	\N	2026-12-09 13:16:33.443
cmxgm9gzx001io069426g32pv	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-09 21:04:39.5
cmxgm9v3v002po069u04bmuiq	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-LICAYSI قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-LICAYSI is pending. Your balance changes only when it is executed.	\N	2026-12-09 21:04:57.787
cmxhywvxc002iqc6lgttvk7ap	cmxg5d6ca002epn66wojh5jmv	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261210-VJJRT0U	+100.00 USD — reference TX-20261210-VJJRT0U	\N	2026-12-10 19:46:33.504
cmxhzk34s004gqc5jnqxu5yh1	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261210-XQT0X0D	−25.00 USD — reference RV-20261210-XQT0X0D	\N	2026-12-10 20:04:35.933
cmxg4rkjv001wpl65n8cr71fv	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-FO2AMRX	+6000.12 USD — reference TX-20261209-FO2AMRX	\N	2026-12-09 12:54:50.827
cmxg4tfzm0024pl5jiqvl3fjd	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261209-E20NQVP	+25.00 USD — reference TX-20261209-E20NQVP	\N	2026-12-09 12:56:18.226
cmxg4v7oy002xpl5jjamml493	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-NXZZYR0 قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-NXZZYR0 is pending. Your balance changes only when it is executed.	\N	2026-12-09 12:57:40.787
cmxg4v7sp0032pl5jebk9up95	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-NXZZYR0	Request DR-20261209-NXZZYR0	\N	2026-12-09 12:57:40.922
cmxg4v7tv0037pl5jby8thidh	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-NXZZYR0	Request DR-20261209-NXZZYR0	\N	2026-12-09 12:57:40.963
cmxg4v7w4003dpl5jxoxqweyw	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+300.00 USD — المرجع TX-20261209-R7FBN4Y	+300.00 USD — reference TX-20261209-R7FBN4Y	\N	2026-12-09 12:57:41.044
cmxg4v7wi003hpl5jyxs2ccul	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم تنفيذ الإيداع	Deposit completed	الطلب DR-20261209-NXZZYR0 مكتمل.	Request DR-20261209-NXZZYR0 is completed.	\N	2026-12-09 12:57:41.058
cmxg4x9m3001ipl5wa3orr6n7	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-09 12:59:16.588
cmxg4xeka002xpl5w76tlc3yv	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-HDQ5FKY قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-HDQ5FKY is pending. Your balance changes only when it is executed.	\N	2026-12-09 12:59:23.002
cmxg4xeou0032pl5wewce6fzp	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-HDQ5FKY	Request DR-20261209-HDQ5FKY	\N	2026-12-09 12:59:23.167
cmxg4xeqi0037pl5wyajcj65e	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-HDQ5FKY	Request DR-20261209-HDQ5FKY	\N	2026-12-09 12:59:23.227
cmxg4xett003dpl5w8dde05vi	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+300.00 USD — المرجع TX-20261209-LV0ZSHM	+300.00 USD — reference TX-20261209-LV0ZSHM	\N	2026-12-09 12:59:23.346
cmxg4xeuc003hpl5wbyc2msnf	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم تنفيذ الإيداع	Deposit completed	الطلب DR-20261209-HDQ5FKY مكتمل.	Request DR-20261209-HDQ5FKY is completed.	\N	2026-12-09 12:59:23.364
cmxg5d4ex0024pn666ewi6euf	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261209-QURBNP2	+25.00 USD — reference TX-20261209-QURBNP2	\N	2026-12-09 13:11:36.346
cmxg5d4i7002cpn66mwfppqgh	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261209-D0XYBKF	−25.00 USD — reference RV-20261209-D0XYBKF	\N	2026-12-09 13:11:36.463
cmxg5ji1m002upn56mos2hmz4	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-0JSGVD8	Request DR-20261209-0JSGVD8	\N	2026-12-09 13:16:33.946
cmxg5ji2e002zpn56kpz742yu	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-0JSGVD8	Request DR-20261209-0JSGVD8	\N	2026-12-09 13:16:33.974
cmxg5ji3z0035pn56ioig3dea	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+300.00 USD — المرجع TX-20261209-CPAN23E	+300.00 USD — reference TX-20261209-CPAN23E	\N	2026-12-09 13:16:34.032
cmxg5ji470039pn56s4mgqdhb	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم تنفيذ الإيداع	Deposit completed	الطلب DR-20261209-0JSGVD8 مكتمل.	Request DR-20261209-0JSGVD8 is completed.	\N	2026-12-09 13:16:34.04
cmxgm9jxz001yo0692g0rfapi	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-V0HLTDF	+6000.12 USD — reference TX-20261209-V0HLTDF	\N	2026-12-09 21:04:43.319
cmxgm9qqz002io069fufwyxle	cmxg5d6ca002epn66wojh5jmv	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-GUTTOMG	+100.00 USD — reference TX-20261209-GUTTOMG	\N	2026-12-09 21:04:52.139
cmxhzibxr003dqc6l72d67op2	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261210-1WOOCRZ قيد المراجعة. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261210-1WOOCRZ is under review. Your balance changes only when it is executed.	\N	2026-12-10 20:03:14.031
cmxhzm195000lqc56bwr6zr6z	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261210-XBDJD2S قيد المراجعة. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261210-XBDJD2S is under review. Your balance changes only when it is executed.	\N	2026-12-10 20:06:06.809
cmxhzm1t90011qc56qlj20nbo	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261210-OPPENZA قيد المراجعة. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261210-OPPENZA is under review. Your balance changes only when it is executed.	\N	2026-12-10 20:06:07.533
cmxhzm2di001iqc56mxxeu3iv	cmxg0z9pr00b7c49gdtwhnhli	SECURITY	تم تقييد عمليات حسابك مؤقتًا	Your account operations are temporarily restricted	الحساب DEMO-100002 مقيد لأسباب تتعلق بالمراجعة. يمكنك تسجيل الدخول ومتابعة رصيدك وسجلك. للاستفسار أو الاعتراض تواصل مع الدعم.	Account DEMO-100002 is restricted pending review. You can still sign in and view your balance and history. To ask or appeal, contact support.	\N	2026-12-10 20:06:08.262
cmxhzm2ix001pqc565hkz73v7	cmxg0z9pr00b7c49gdtwhnhli	ACCOUNT	تم رفع التقييد عن حسابك	The restriction on your account was lifted	الحساب DEMO-100002 عاد نشطًا.	Account DEMO-100002 is active again.	\N	2026-12-10 20:06:08.457
cmxhzm5qy0048qc568mkole21	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261210-XVEHFT6	+25.00 USD — reference TX-20261210-XVEHFT6	\N	2026-12-10 20:06:12.634
cmxg4rlee0022pl65ppu1yd2f	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261209-OUUVNI5	+25.00 USD — reference TX-20261209-OUUVNI5	\N	2026-12-09 12:54:51.926
cmxg4rli8002apl65nrgt32ml	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261209-0ITBJTD	−25.00 USD — reference RV-20261209-0ITBJTD	\N	2026-12-09 12:54:52.064
cmxg4tg4z002cpl5jola8w5y5	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261209-EOXHULZ	−25.00 USD — reference RV-20261209-EOXHULZ	\N	2026-12-09 12:56:18.42
cmxg4tjch002qpl5j27zy7rrw	cmxg4tj4z002epl5js7skq5ok	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-ES8G0H8	+100.00 USD — reference TX-20261209-ES8G0H8	\N	2026-12-09 12:56:22.577
cmxg0z9jc009fc49gfjfcugea	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: ربح تداول	New transaction: Trading profit	+350.02 USD — المرجع TX-20261209-CKR7PL5	+350.02 USD — reference TX-20261209-CKR7PL5	\N	2026-12-09 11:08:51.337
cmxg0z9k9009kc49g6xyqj1nm	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: خسارة تداول	New transaction: Trading loss	−59.68 USD — المرجع TX-20261209-PJE2PWF	−59.68 USD — reference TX-20261209-PJE2PWF	\N	2026-12-09 11:08:51.37
cmxg0z9l6009pc49g1fi60to4	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: ربح تداول	New transaction: Trading profit	+416.96 USD — المرجع TX-20261209-0UYBKCT	+416.96 USD — reference TX-20261209-0UYBKCT	\N	2026-12-09 11:08:51.402
cmxg0z9m3009uc49gndbh9w3p	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: خسارة تداول	New transaction: Trading loss	−67.33 USD — المرجع TX-20261209-IXONZFY	−67.33 USD — reference TX-20261209-IXONZFY	\N	2026-12-09 11:08:51.436
cmxg0z9n600a9c49ge4dxq8ma	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: رسوم	New transaction: Fee	−15.00 USD — المرجع TX-20261209-V0PX0NV	−15.00 USD — reference TX-20261209-V0PX0NV	\N	2026-12-09 11:08:51.474
cmxg0z9oe00azc49gk220186j	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: مكافأة	New transaction: Bonus	+100.00 USD — المرجع TX-20261209-ZQBXLAL	+100.00 USD — reference TX-20261209-ZQBXLAL	\N	2026-12-09 11:08:51.519
cmxg0z9pl00b5c49gp7l8i9sl	cmxg0z7h3000bc49gc5bu0t6r	ADMIN_MESSAGE	مرحبًا بك في البيئة التجريبية	Welcome to the demo environment	جميع البيانات في هذا الحساب افتراضية لأغراض الاختبار.	All data in this account is fictitious, for testing only.	\N	2026-12-09 11:08:51.561
cmxg4vq61001ipl5j99b4mxhp	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-09 12:58:04.729
cmxg4vryp002cpl5jmvnqrv9t	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261209-W4PFQAP	−25.00 USD — reference RV-20261209-W4PFQAP	\N	2026-12-09 12:58:07.058
cmxg4vv720032pl5j7kd8a4kn	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-RL90EEO	Request DR-20261209-RL90EEO	\N	2026-12-09 12:58:11.246
cmxg4vv8l0037pl5jzx00yvny	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-RL90EEO	Request DR-20261209-RL90EEO	\N	2026-12-09 12:58:11.301
cmxg4vvba003dpl5jqv93r2s3	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+300.00 USD — المرجع TX-20261209-ILZJ8JZ	+300.00 USD — reference TX-20261209-ILZJ8JZ	\N	2026-12-09 12:58:11.398
cmxg4vvc6003hpl5jwmswud19	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم تنفيذ الإيداع	Deposit completed	الطلب DR-20261209-RL90EEO مكتمل.	Request DR-20261209-RL90EEO is completed.	\N	2026-12-09 12:58:11.43
cmxg4xaqd001ypl5w5q37p03v	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-WYM00LR	+6000.12 USD — reference TX-20261209-WYM00LR	\N	2026-12-09 12:59:18.037
cmxg4xdy5002qpl5wzl5srqtq	cmxg4xdpz002epl5wory6j0p5	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-EORBKTR	+100.00 USD — reference TX-20261209-EORBKTR	\N	2026-12-09 12:59:22.205
cmxg5d6jt002qpn66fjhbotx1	cmxg5d6ca002epn66wojh5jmv	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-DLT0W0O	+100.00 USD — reference TX-20261209-DLT0W0O	\N	2026-12-09 13:11:39.114
cmxg5jpy9001ipn5625638pkc	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-09 13:16:44.194
cmxgm9kg90024o0691nsk9o9x	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261209-KW7EIXN	+25.00 USD — reference TX-20261209-KW7EIXN	\N	2026-12-09 21:04:43.976
cmxhzicle003tqc6l2gh4mv6v	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261210-GUU4MHE قيد المراجعة. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261210-GUU4MHE is under review. Your balance changes only when it is executed.	\N	2026-12-10 20:03:14.883
cmxhzm4pb003mqc56xq40sjj6	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-10 20:06:11.28
cmxhzm5en0042qc56lih9n017	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261210-PDAUED9	+6000.12 USD — reference TX-20261210-PDAUED9	\N	2026-12-10 20:06:12.191
cmxg0zc4x00nxc49gqnqtybmm	cmxg0z9pr00b7c49gdtwhnhli	ADMIN_MESSAGE	مرحبًا بك في البيئة التجريبية	Welcome to the demo environment	جميع البيانات في هذا الحساب افتراضية لأغراض الاختبار.	All data in this account is fictitious, for testing only.	\N	2026-12-09 11:08:54.705
cmxg0zemu012fc49gcu1svj2d	cmxg0zc5100nzc49gzg0l5c08	ADMIN_MESSAGE	مرحبًا بك في البيئة التجريبية	Welcome to the demo environment	جميع البيانات في هذا الحساب افتراضية لأغراض الاختبار.	All data in this account is fictitious, for testing only.	\N	2026-12-09 11:08:57.942
cmxg4rpco002opl65ibqsfh7n	cmxg4rp17002cpl6588y18mqi	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-LSFQAW4	+100.00 USD — reference TX-20261209-LSFQAW4	\N	2026-12-09 12:54:57.049
cmxg4tk770032pl5j0fyf5f8i	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-LEEJF90	Request DR-20261209-LEEJF90	\N	2026-12-09 12:56:23.683
cmxg4tk8z0037pl5j1x9bokyk	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-LEEJF90	Request DR-20261209-LEEJF90	\N	2026-12-09 12:56:23.747
cmxg4vrc3001ypl5jtrv2hzs1	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-VLY0AEX	+6000.12 USD — reference TX-20261209-VLY0AEX	\N	2026-12-09 12:58:06.243
cmxg4xava0024pl5wahkg8lur	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261209-D6ML5MF	+25.00 USD — reference TX-20261209-D6ML5MF	\N	2026-12-09 12:59:18.214
cmxg5d6y3002xpn66fnxo2z6s	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-RC6T8LB قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-RC6T8LB is pending. Your balance changes only when it is executed.	\N	2026-12-09 13:11:39.628
cmxg5jqmp001ypn560n0dnuyu	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-F9FBREI	+6000.12 USD — reference TX-20261209-F9FBREI	\N	2026-12-09 13:16:45.073
cmxgm9lfs002co0696vvftmts	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261209-M419ZQE	−25.00 USD — reference RV-20261209-M419ZQE	\N	2026-12-09 21:04:45.256
cmxhzie91004aqc6ltr1rcfnh	cmxg0z9pr00b7c49gdtwhnhli	SECURITY	تم تقييد عمليات حسابك مؤقتًا	Your account operations are temporarily restricted	الحساب DEMO-100002 مقيد لأسباب تتعلق بالمراجعة. يمكنك تسجيل الدخول ومتابعة رصيدك وسجلك. للاستفسار أو الاعتراض تواصل مع الدعم.	Account DEMO-100002 is restricted pending review. You can still sign in and view your balance and history. To ask or appeal, contact support.	\N	2026-12-10 20:03:17.029
cmxhziel4004hqc6la37fakgj	cmxg0z9pr00b7c49gdtwhnhli	ACCOUNT	تم رفع التقييد عن حسابك	The restriction on your account was lifted	الحساب DEMO-100002 عاد نشطًا.	Account DEMO-100002 is active again.	\N	2026-12-10 20:03:17.465
cmxhzm5uu004gqc56ci9j85li	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261210-ZV0LU5R	−25.00 USD — reference RV-20261210-ZV0LU5R	\N	2026-12-10 20:06:12.774
cmxhzm8770053qc56o0ry3ooa	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261210-0MI5TTE	Request DR-20261210-0MI5TTE	\N	2026-12-10 20:06:15.812
cmxhzm8880058qc56z6a1pvgt	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261210-0MI5TTE	Request DR-20261210-0MI5TTE	\N	2026-12-10 20:06:15.848
cmxhzm89p005eqc56vbwszmb0	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+300.00 USD — المرجع TX-20261210-0R5RNMB	+300.00 USD — reference TX-20261210-0R5RNMB	\N	2026-12-10 20:06:15.901
cmxhzm89w005iqc56pm5ndb5m	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم تنفيذ الإيداع	Deposit completed	الطلب DR-20261210-0MI5TTE مكتمل.	Request DR-20261210-0MI5TTE is completed.	\N	2026-12-10 20:06:15.909
cmxg4rsh6002vpl65el9uws1p	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-PVVVM8I قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-PVVVM8I is pending. Your balance changes only when it is executed.	\N	2026-12-09 12:55:01.098
cmxg4ufq00012pl5wrl5es5df	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-YDUNMEW	+6000.12 USD — reference TX-20261209-YDUNMEW	\N	2026-12-09 12:57:04.537
cmxg4ugj0001gpl5wqs54xo5q	cmxg4ugaf0014pl5wiiqxrxsz	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-KVFXLLU	+100.00 USD — reference TX-20261209-KVFXLLU	\N	2026-12-09 12:57:05.58
cmxg4vru90024pl5jaufj0ovm	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261209-CBAC0RI	+25.00 USD — reference TX-20261209-CBAC0RI	\N	2026-12-09 12:58:06.897
cmxg4xazq002cpl5wb3aesf70	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261209-6FG0EG5	−25.00 USD — reference RV-20261209-6FG0EG5	\N	2026-12-09 12:59:18.374
cmxg5d70y0032pn668x7m8aov	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-RC6T8LB	Request DR-20261209-RC6T8LB	\N	2026-12-09 13:11:39.731
cmxg5d7230037pn66lrj61znh	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-RC6T8LB	Request DR-20261209-RC6T8LB	\N	2026-12-09 13:11:39.771
cmxg5d73k003dpn66l0dq6bkp	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+300.00 USD — المرجع TX-20261209-RRUHX0U	+300.00 USD — reference TX-20261209-RRUHX0U	\N	2026-12-09 13:11:39.825
cmxg5d73v003hpn66krbmr2oi	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم تنفيذ الإيداع	Deposit completed	الطلب DR-20261209-RC6T8LB مكتمل.	Request DR-20261209-RC6T8LB is completed.	\N	2026-12-09 13:11:39.835
cmxg5jqx50024pn569yote15c	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261209-ZFLZBH7	+25.00 USD — reference TX-20261209-ZFLZBH7	\N	2026-12-09 13:16:45.449
cmxg5jski002ipn56tspqk016	cmxg5d6ca002epn66wojh5jmv	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-D4GFF1H	+100.00 USD — reference TX-20261209-D4GFF1H	\N	2026-12-09 13:16:47.586
cmxg5jsv9002ppn568i500t8y	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-JVIWX7Y قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-JVIWX7Y is pending. Your balance changes only when it is executed.	\N	2026-12-09 13:16:47.973
cmxgm9v9q002uo0690atq1l17	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-LICAYSI	Request DR-20261209-LICAYSI	\N	2026-12-09 21:04:57.998
cmxgm9vbn002zo069fmje8o1m	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-LICAYSI	Request DR-20261209-LICAYSI	\N	2026-12-09 21:04:58.067
cmxgm9veg0035o069dwe5ze84	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+300.00 USD — المرجع TX-20261209-549W0DA	+300.00 USD — reference TX-20261209-549W0DA	\N	2026-12-09 21:04:58.168
cmxgm9vez0039o0694jazrvz9	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم تنفيذ الإيداع	Deposit completed	الطلب DR-20261209-LICAYSI مكتمل.	Request DR-20261209-LICAYSI is completed.	\N	2026-12-09 21:04:58.188
cmxhzjyg8000lqc5jht506jju	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261210-LQEIRY3 قيد المراجعة. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261210-LQEIRY3 is under review. Your balance changes only when it is executed.	\N	2026-12-10 20:04:29.865
cmxhzjzs8001iqc5jqcuxjl60	cmxg0z9pr00b7c49gdtwhnhli	SECURITY	تم تقييد عمليات حسابك مؤقتًا	Your account operations are temporarily restricted	الحساب DEMO-100002 مقيد لأسباب تتعلق بالمراجعة. يمكنك تسجيل الدخول ومتابعة رصيدك وسجلك. للاستفسار أو الاعتراض تواصل مع الدعم.	Account DEMO-100002 is restricted pending review. You can still sign in and view your balance and history. To ask or appeal, contact support.	\N	2026-12-10 20:04:31.593
cmxhzm7mm004mqc56oyj5ufka	cmxg5d6ca002epn66wojh5jmv	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261210-SF2DXEP	+100.00 USD — reference TX-20261210-SF2DXEP	\N	2026-12-10 20:06:15.07
cmxg0zbz100m4c49gc5jn5jdx	cmxg0z9pr00b7c49gdtwhnhli	TRANSACTION	عملية جديدة: ربح تداول	New transaction: Trading profit	+64.34 EUR — المرجع TX-20261209-YQ0BUO7	+64.34 EUR — reference TX-20261209-YQ0BUO7	\N	2026-12-09 11:08:54.494
cmxg0zc0100m9c49gdsc2gow8	cmxg0z9pr00b7c49gdtwhnhli	TRANSACTION	عملية جديدة: خسارة تداول	New transaction: Trading loss	−17.34 EUR — المرجع TX-20261209-EEH0LES	−17.34 EUR — reference TX-20261209-EEH0LES	\N	2026-12-09 11:08:54.53
cmxg0zc0y00mec49gmagfkrly	cmxg0z9pr00b7c49gdtwhnhli	TRANSACTION	عملية جديدة: ربح تداول	New transaction: Trading profit	+145.44 EUR — المرجع TX-20261209-PJNWQUQ	+145.44 EUR — reference TX-20261209-PJNWQUQ	\N	2026-12-09 11:08:54.563
cmxg0zc1w00mjc49g4l7d4eb4	cmxg0z9pr00b7c49gdtwhnhli	TRANSACTION	عملية جديدة: خسارة تداول	New transaction: Trading loss	−45.24 EUR — المرجع TX-20261209-ZYXQFGG	−45.24 EUR — reference TX-20261209-ZYXQFGG	\N	2026-12-09 11:08:54.596
cmxg0zc2z00n0c49gxmr1u6vm	cmxg0z9pr00b7c49gdtwhnhli	TRANSACTION	عملية جديدة: رسوم	New transaction: Fee	−15.00 EUR — المرجع TX-20261209-XCUJ9CK	−15.00 EUR — reference TX-20261209-XCUJ9CK	\N	2026-12-09 11:08:54.635
cmxg0zc4a00nrc49gdabxxgvp	cmxg0z9pr00b7c49gdtwhnhli	TRANSACTION	عملية جديدة: مكافأة	New transaction: Bonus	+100.00 EUR — المرجع TX-20261209-RIOX7AH	+100.00 EUR — reference TX-20261209-RIOX7AH	\N	2026-12-09 11:08:54.682
cmxg4rsq60030pl65prxeid2b	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-PVVVM8I	Request DR-20261209-PVVVM8I	\N	2026-12-09 12:55:01.422
cmxg4rstl0035pl65ghb5bq2e	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-PVVVM8I	Request DR-20261209-PVVVM8I	\N	2026-12-09 12:55:01.546
cmxg4rsyj003bpl6561imzv85	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+300.00 USD — المرجع TX-20261209-I2I7ADR	+300.00 USD — reference TX-20261209-I2I7ADR	\N	2026-12-09 12:55:01.724
cmxg4rszc003fpl6547oh4z7o	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم تنفيذ الإيداع	Deposit completed	الطلب DR-20261209-PVVVM8I مكتمل.	Request DR-20261209-PVVVM8I is completed.	\N	2026-12-09 12:55:01.752
cmxg4uh8v001npl5wvifl53n2	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-LEOFX4R قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-LEOFX4R is pending. Your balance changes only when it is executed.	\N	2026-12-09 12:57:06.512
cmxg4vul6002qpl5jgyf53sf2	cmxg4vudl002epl5jsg75sct9	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-WNSUIVN	+100.00 USD — reference TX-20261209-WNSUIVN	\N	2026-12-09 12:58:10.459
cmxg4xvky001ipl5jxt4587wu	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-09 12:59:45.059
cmxg4xwm0001ypl5jn3bt55p8	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-WAFJ4OP	+6000.12 USD — reference TX-20261209-WAFJ4OP	\N	2026-12-09 12:59:46.392
cmxg5jezl001ipn56tefetn9j	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-09 13:16:29.985
cmxg5jhyr002ppn5680k1ysrm	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-0JSGVD8 قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-0JSGVD8 is pending. Your balance changes only when it is executed.	\N	2026-12-09 13:16:33.844
cmxg5jqzx002cpn567vlf21do	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261209-TSNSNWZ	−25.00 USD — reference RV-20261209-TSNSNWZ	\N	2026-12-09 13:16:45.55
cmxg5jsy9002upn56ve02s864	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-JVIWX7Y	Request DR-20261209-JVIWX7Y	\N	2026-12-09 13:16:48.081
cmxg5jsz2002zpn56y6u2oihn	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-JVIWX7Y	Request DR-20261209-JVIWX7Y	\N	2026-12-09 13:16:48.111
cmxg5jt0g0035pn56iz8dkucb	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+300.00 USD — المرجع TX-20261209-9UAVBOO	+300.00 USD — reference TX-20261209-9UAVBOO	\N	2026-12-09 13:16:48.16
cmxg5jt0o0039pn5618529n73	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم تنفيذ الإيداع	Deposit completed	الطلب DR-20261209-JVIWX7Y مكتمل.	Request DR-20261209-JVIWX7Y is completed.	\N	2026-12-09 13:16:48.169
cmxhyqr5g001iqc6lutuu2w2z	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-10 19:41:47.38
cmxhzjz0u0011qc5j540esm7c	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261210-YJWUFXU قيد المراجعة. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261210-YJWUFXU is under review. Your balance changes only when it is executed.	\N	2026-12-10 20:04:30.607
cmxhzm84o004yqc564s7z45yp	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261210-0MI5TTE قيد المراجعة. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261210-0MI5TTE is under review. Your balance changes only when it is executed.	\N	2026-12-10 20:06:15.721
cmxg4s7ok0052pl65rlnvjyey	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-EIGRXGS	+6000.12 USD — reference TX-20261209-EIGRXGS	\N	2026-12-09 12:55:20.805
cmxg4s7yz005gpl65wtamdzex	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261209-KPKDEX9	−25.00 USD — reference RV-20261209-KPKDEX9	\N	2026-12-09 12:55:21.179
cmxg4sd3u0061pl65crwp8nic	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-DHBFMNA قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-DHBFMNA is pending. Your balance changes only when it is executed.	\N	2026-12-09 12:55:27.834
cmxg4sd6l0066pl65ymzyxp5b	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-DHBFMNA	Request DR-20261209-DHBFMNA	\N	2026-12-09 12:55:27.933
cmxg4sd7m006bpl65c1bjcg8w	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-DHBFMNA	Request DR-20261209-DHBFMNA	\N	2026-12-09 12:55:27.97
cmxg4uheg001spl5wzqzb0bs1	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-LEOFX4R	Request DR-20261209-LEOFX4R	\N	2026-12-09 12:57:06.713
cmxg4uhfu001xpl5wxitco9r9	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-LEOFX4R	Request DR-20261209-LEOFX4R	\N	2026-12-09 12:57:06.763
cmxg4vv46002xpl5jsp442kby	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-RL90EEO قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-RL90EEO is pending. Your balance changes only when it is executed.	\N	2026-12-09 12:58:11.142
cmxg4xx2p0024pl5jkemwpel6	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261209-JOX9U0D	+25.00 USD — reference TX-20261209-JOX9U0D	\N	2026-12-09 12:59:46.993
cmxg4y0oc0032pl5jxhid3z3a	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-ISUAVIE	Request DR-20261209-ISUAVIE	\N	2026-12-09 12:59:51.66
cmxg4y0qh0037pl5jtr5k7p5i	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-ISUAVIE	Request DR-20261209-ISUAVIE	\N	2026-12-09 12:59:51.738
cmxg4y0u1003dpl5jq6yfnvdb	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+300.00 USD — المرجع TX-20261209-HOQBBHZ	+300.00 USD — reference TX-20261209-HOQBBHZ	\N	2026-12-09 12:59:51.866
cmxg4y0un003hpl5jy8i9eeu1	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم تنفيذ الإيداع	Deposit completed	الطلب DR-20261209-ISUAVIE مكتمل.	Request DR-20261209-ISUAVIE is completed.	\N	2026-12-09 12:59:51.888
cmxg5jfpo001ypn56bgdqsug7	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-RAPBLM0	+6000.12 USD — reference TX-20261209-RAPBLM0	\N	2026-12-09 13:16:30.924
cmxgm720o001io06wlbvqtp31	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-09 21:02:46.776
cmxgm73ay001yo06w26lbk4g8	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-BWCE07K	+6000.12 USD — reference TX-20261209-BWCE07K	\N	2026-12-09 21:02:48.442
cmxgm76pm002io06wlnvsqjh3	cmxg5d6ca002epn66wojh5jmv	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-ISPH3H0	+100.00 USD — reference TX-20261209-ISPH3H0	\N	2026-12-09 21:02:52.858
cmxhyqrya001yqc6lbotvotqk	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261210-X8AGPAM	+6000.12 USD — reference TX-20261210-X8AGPAM	\N	2026-12-10 19:41:48.419
cmxhzk00b001pqc5jvrd1sw88	cmxg0z9pr00b7c49gdtwhnhli	ACCOUNT	تم رفع التقييد عن حسابك	The restriction on your account was lifted	الحساب DEMO-100002 عاد نشطًا.	Account DEMO-100002 is active again.	\N	2026-12-10 20:04:31.884
cmxhzk31i0048qc5joo4onx5z	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261210-BGAMYR2	+25.00 USD — reference TX-20261210-BGAMYR2	\N	2026-12-10 20:04:35.814
cmxg4s7td0058pl65sy6lm49n	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261209-PL3SSU9	+25.00 USD — reference TX-20261209-PL3SSU9	\N	2026-12-09 12:55:20.977
cmxg4v32l001ipl5jtfn48umk	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-09 12:57:34.797
cmxg4v4ie002cpl5jbct6i4yu	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261209-LIT0GSB	−25.00 USD — reference RV-20261209-LIT0GSB	\N	2026-12-09 12:57:36.663
cmxg4wf2o001ipl5js10br3v7	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-09 12:58:37.008
cmxg4wmgg002qpl5j6zyrn90i	cmxg4wlvl002epl5jgi6214ou	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-IQ3GSCI	+100.00 USD — reference TX-20261209-IQ3GSCI	\N	2026-12-09 12:58:46.577
cmxg4xx6h002cpl5jw1wml9un	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261209-4RRMIIN	−25.00 USD — reference RV-20261209-4RRMIIN	\N	2026-12-09 12:59:47.129
cmxg4xzvk002qpl5j9o8gfqn8	cmxg4xzni002epl5j3lgsuqpo	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261209-KSPCPSH	+100.00 USD — reference TX-20261209-KSPCPSH	\N	2026-12-09 12:59:50.624
cmxg5jg060024pn562bmarloo	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261209-30JMHGI	+25.00 USD — reference TX-20261209-30JMHGI	\N	2026-12-09 13:16:31.302
cmxgm73t20024o06wiun1dmf7	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261209-R7RTRQ8	+25.00 USD — reference TX-20261209-R7RTRQ8	\N	2026-12-09 21:02:49.094
cmxhyqsa90024qc6l3vr6fmae	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261210-FTKR6WD	+25.00 USD — reference TX-20261210-FTKR6WD	\N	2026-12-10 19:41:48.85
cmxhzk20q003mqc5j21e6do58	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-10 20:04:34.49
cmxhzk4qd004mqc5jy018w7c2	cmxg5d6ca002epn66wojh5jmv	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+100.00 USD — المرجع TX-20261210-V703AVC	+100.00 USD — reference TX-20261210-V703AVC	\N	2026-12-10 20:04:38.005
cmxg4tc26001cpl5jpewnsf2s	cmxg0zc5100nzc49gzg0l5c08	SECURITY	تم قفل الدخول مؤقتًا	Sign-in temporarily locked	تم تسجيل عدة محاولات دخول فاشلة على حسابك.	Several failed sign-in attempts were made on your account.	\N	2026-12-09 12:56:13.134
cmxg4tk2d002xpl5j6rdzlqnm	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-LEEJF90 قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-LEEJF90 is pending. Your balance changes only when it is executed.	\N	2026-12-09 12:56:23.509
cmxg4v499001ypl5jx0ctws7e	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-TA0WGRD	+6000.12 USD — reference TX-20261209-TA0WGRD	\N	2026-12-09 12:57:36.333
cmxg4wg8n001ypl5juwoiz17l	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261209-NGZVVCT	+6000.12 USD — reference TX-20261209-NGZVVCT	\N	2026-12-09 12:58:38.52
cmxg4wgvt0024pl5jttk3m30j	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إضافة رصيد	New transaction: Balance credit	+25.00 USD — المرجع TX-20261209-A0UGB0J	+25.00 USD — reference TX-20261209-A0UGB0J	\N	2026-12-09 12:58:39.354
cmxg0zegi010pc49gbv2ptncy	cmxg0zc5100nzc49gzg0l5c08	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+8851.44 USD — المرجع TX-20261209-HMJYPJG	+8851.44 USD — reference TX-20261209-HMJYPJG	\N	2026-12-09 11:08:57.714
cmxg0zehu010uc49gw3s56bs5	cmxg0zc5100nzc49gzg0l5c08	TRANSACTION	عملية جديدة: سحب	New transaction: Withdrawal	−3414.13 USD — المرجع TX-20261209-EJPRRQG	−3414.13 USD — reference TX-20261209-EJPRRQG	\N	2026-12-09 11:08:57.763
cmxg0zein010zc49gvj5vvyp7	cmxg0zc5100nzc49gzg0l5c08	TRANSACTION	عملية جديدة: ربح تداول	New transaction: Trading profit	+404.55 USD — المرجع TX-20261209-ARLDWI4	+404.55 USD — reference TX-20261209-ARLDWI4	\N	2026-12-09 11:08:57.791
cmxg0zeju0114c49gd2bj42gv	cmxg0zc5100nzc49gzg0l5c08	TRANSACTION	عملية جديدة: خسارة تداول	New transaction: Trading loss	−216.08 USD — المرجع TX-20261209-EXDC0BC	−216.08 USD — reference TX-20261209-EXDC0BC	\N	2026-12-09 11:08:57.835
cmxg0zel3011jc49gl0m9sinz	cmxg0zc5100nzc49gzg0l5c08	TRANSACTION	عملية جديدة: رسوم	New transaction: Fee	−15.00 USD — المرجع TX-20261209-E1IVYWQ	−15.00 USD — reference TX-20261209-E1IVYWQ	\N	2026-12-09 11:08:57.88
cmxg0zem70129c49gshaib6lm	cmxg0zc5100nzc49gzg0l5c08	TRANSACTION	عملية جديدة: مكافأة	New transaction: Bonus	+100.00 USD — المرجع TX-20261209-ZVYVYSB	+100.00 USD — reference TX-20261209-ZVYVYSB	\N	2026-12-09 11:08:57.919
cmxg4wnmd002xpl5jvpguk8us	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-XLRLEEY قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-XLRLEEY is pending. Your balance changes only when it is executed.	\N	2026-12-09 12:58:48.085
cmxg4y0g6002xpl5jpt8m8oe2	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-ISUAVIE قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-ISUAVIE is pending. Your balance changes only when it is executed.	\N	2026-12-09 12:59:51.366
cmxg5jg3a002cpn56lczncje1	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261209-ESWYCFQ	−25.00 USD — reference RV-20261209-ESWYCFQ	\N	2026-12-09 13:16:31.415
cmxgm73zo002co06wjqsv5bik	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261209-5EMQ6UK	−25.00 USD — reference RV-20261209-5EMQ6UK	\N	2026-12-09 21:02:49.332
cmxgm779z002po06wrnk378fq	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم استلام طلب الإيداع	Deposit request received	الطلب DR-20261209-MPVBLLO قيد الانتظار. لن يتغير رصيدك حتى يتم التنفيذ.	Request DR-20261209-MPVBLLO is pending. Your balance changes only when it is executed.	\N	2026-12-09 21:02:53.591
cmxgm77f0002uo06wqx8jgp54	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: قيد المراجعة	Request update: Under review	الطلب DR-20261209-MPVBLLO	Request DR-20261209-MPVBLLO	\N	2026-12-09 21:02:53.773
cmxgm77gu002zo06wz95rzakn	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تحديث الطلب: تمت الموافقة	Request update: Approved	الطلب DR-20261209-MPVBLLO	Request DR-20261209-MPVBLLO	\N	2026-12-09 21:02:53.839
cmxgm77jg0035o06wrf1di7t8	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+300.00 USD — المرجع TX-20261209-NGKXULN	+300.00 USD — reference TX-20261209-NGKXULN	\N	2026-12-09 21:02:53.933
cmxgm77k00039o06w9dltz6ts	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	تم تنفيذ الإيداع	Deposit completed	الطلب DR-20261209-MPVBLLO مكتمل.	Request DR-20261209-MPVBLLO is completed.	\N	2026-12-09 21:02:53.952
cmxhyqseh002cqc6lpmftjh8n	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: عملية عكسية	New transaction: Reversal	−25.00 USD — المرجع RV-20261210-7I6IVDG	−25.00 USD — reference RV-20261210-7I6IVDG	\N	2026-12-10 19:41:49.001
cmxhzk2r20042qc5jeihchk76	cmxg0z7h3000bc49gc5bu0t6r	TRANSACTION	عملية جديدة: إيداع	New transaction: Deposit	+6000.12 USD — المرجع TX-20261210-RNY2UCO	+6000.12 USD — reference TX-20261210-RNY2UCO	\N	2026-12-10 20:04:35.438
\.


--
-- Data for Name: OtpChallenge; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."OtpChallenge" (id, "userId", purpose, "accountId", amount, currency, "codeHash", "expiresAt", attempts, "maxAttempts", "sendCount", "lastSentAt", "consumedAt", "canceledAt", "depositRequestId", "withdrawalRequestId", "createdAt") FROM stdin;
cmxhyxlbs002mqc6lmpd4p3f0	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	cmxg0z7hk000ec49gw00ker8c	300.0000	USD	2b53153802f6fe7704176514a5fa9947a6554341302a9c83f0af2a96c2543f06	2026-12-10 19:52:06.401	0	5	1	2026-12-10 19:47:06.401	\N	\N	cmxhyxla4002kqc6lyvyry2w5	\N	2026-12-10 19:47:06.424
cmxhzibe6002zqc6lk9uelw6l	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	cmxg0z7hk000ec49gw00ker8c	500.0000	USD	0ab390911101031e99e910c1525ab6dfb4e399fb53316cb71d9890cd5312ae54	2026-12-10 20:08:13.309	0	5	1	2026-12-10 20:03:13.309	2026-12-10 20:03:14.02	\N	cmxhzibdi002xqc6lejf9c05m	\N	2026-12-10 20:03:13.326
cmxhzicfs003lqc6lbwffuuts	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	cmxg0z7hk000ec49gw00ker8c	123.0000	USD	180d28d6672ac3e0d128798a2552c041e837471c210b023efaaa85788b19253a	2026-12-10 20:08:14.676	0	5	1	2026-12-10 20:03:14.676	2026-12-10 20:03:14.868	\N	cmxhzicfl003jqc6l4tvsl85p	\N	2026-12-10 20:03:14.681
cmxhzif1j004pqc6lfok24x3x	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	cmxg0z7hk000ec49gw00ker8c	200.0000	USD	83f37b3224ed3e846fbb1a5f974c0a1b18c6d15ecb1cdb3912a720a2d48ffcc3	2026-12-10 20:08:18.052	0	5	1	2026-12-10 20:03:18.052	\N	2026-12-10 20:03:18.192	cmxhzif1d004nqc6lbow9exfw	\N	2026-12-10 20:03:18.055
cmxhzjy4f0007qc5jpf0tt1cc	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	cmxg0z7hk000ec49gw00ker8c	500.0000	USD	92f0c1bc4d7285e43fd0b495cacdd51a6495d1a08bc4932979323c4b7fa9673c	2026-12-10 20:09:29.433	0	5	1	2026-12-10 20:04:29.433	2026-12-10 20:04:29.853	\N	cmxhzjy440005qc5j0js63lym	\N	2026-12-10 20:04:29.439
cmxhzjywx000tqc5jht8gjffy	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	cmxg0z7hk000ec49gw00ker8c	123.0000	USD	1095b93e26f10076907e2184dc660e49d4d9776729581e637a11afe9fd6271a0	2026-12-10 20:09:30.461	0	5	1	2026-12-10 20:04:30.461	2026-12-10 20:04:30.598	\N	cmxhzjywp000rqc5jwnovwa8q	\N	2026-12-10 20:04:30.466
cmxhzk0df001xqc5j1fqr4nr4	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	cmxg0z7hk000ec49gw00ker8c	200.0000	USD	7de8023e66ad45d68f511c5405351cffd82720c7554f5271f41b5b81caac2059	2026-12-10 20:09:32.353	0	5	1	2026-12-10 20:04:32.353	\N	2026-12-10 20:04:32.509	cmxhzk0db001vqc5jhqok407s	\N	2026-12-10 20:04:32.355
cmxhzk52d004qqc5jm2n1k78r	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	cmxg0z7hk000ec49gw00ker8c	300.0000	USD	6dd06e6fd3ca278177b38073db07e6c44ab4cc482fff98b310ddcdc8f669dbfe	2026-12-10 20:09:38.432	0	5	1	2026-12-10 20:04:38.432	\N	\N	cmxhzk524004oqc5j4hsaarie	\N	2026-12-10 20:04:38.437
cmxhzm0xx0007qc56wpgeav1f	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	cmxg0z7hk000ec49gw00ker8c	500.0000	USD	8fb533d582401c5399249f4c9c29c46b2fedc727cec3b1608afd83781896ee71	2026-12-10 20:11:06.4	0	5	1	2026-12-10 20:06:06.4	2026-12-10 20:06:06.797	\N	cmxhzm0xn0005qc566hii1p3j	\N	2026-12-10 20:06:06.405
cmxhzm1pj000tqc563q7z642m	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	cmxg0z7hk000ec49gw00ker8c	123.0000	USD	85759afb0ce8b15efbef04975404c9faeaa134322f9783d1ed1a73f917d33e83	2026-12-10 20:11:07.397	0	5	1	2026-12-10 20:06:07.397	2026-12-10 20:06:07.527	\N	cmxhzm1pf000rqc56q8lzi8at	\N	2026-12-10 20:06:07.4
cmxhzm2y9001xqc56edtqxfag	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	cmxg0z7hk000ec49gw00ker8c	200.0000	USD	1b80db831c04a7d5b166d449f83bb2cdfcd048ea0f29133dc3fd2d4c1e92f143	2026-12-10 20:11:09.005	0	5	1	2026-12-10 20:06:09.005	\N	2026-12-10 20:06:09.14	cmxhzm2y2001vqc56bdwe7uwy	\N	2026-12-10 20:06:09.009
cmxhzm7zi004qqc56wtu9kx0l	cmxg0z7h3000bc49gc5bu0t6r	DEPOSIT	cmxg0z7hk000ec49gw00ker8c	300.0000	USD	bd1f7af07e0eda886cf7b2bd524312494d841f893bc2a1de2903fdb6c46d95fc	2026-12-10 20:11:15.53	0	5	1	2026-12-10 20:06:15.53	2026-12-10 20:06:15.715	\N	cmxhzm7zb004oqc56dxwrt497	\N	2026-12-10 20:06:15.535
\.


--
-- Data for Name: PaymentMethod; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."PaymentMethod" (id, key, "nameAr", "nameEn", kind, "descAr", "descEn", "logoUrl", "processingTimeAr", "processingTimeEn", "isIntegrated", "depositEnabled", "withdrawalEnabled", "sortOrder", "isActive", "feeFixed", "feePercent", "maxAmount", "minAmount") FROM stdin;
cmxg0z4kg001nc4w4usumc8qt	visa	Visa	Visa	CARD			/assets/payments/visa.svg			f	f	f	0	t	\N	\N	\N	\N
cmxg0z4kh001oc4w48iaufohi	mastercard	Mastercard	Mastercard	CARD			/assets/payments/mastercard.svg			f	f	f	1	t	\N	\N	\N	\N
cmxg0z4kh001pc4w4hwpi6k5r	apple-pay	Apple Pay	Apple Pay	WALLET			/assets/payments/apple-pay.svg			f	f	f	2	t	\N	\N	\N	\N
cmxg0z4kh001qc4w4bbnu9szz	google-pay	Google Pay	Google Pay	WALLET			/assets/payments/google-pay.svg			f	f	f	3	t	\N	\N	\N	\N
cmxg0z4kh001sc4w470lp8otp	e-wallets	المحافظ الإلكترونية	Electronic wallets	WALLET			/assets/payments/wallet.svg			f	f	f	5	t	\N	\N	\N	\N
cmxg0z4kh001tc4w4g9nxaaic	crypto	الدفع بالعملات الرقمية	Cryptocurrency payments	CRYPTO			/assets/payments/crypto.svg			f	f	f	6	t	\N	\N	\N	\N
cmxg0z4kh001rc4w4y152m29c	bank-transfer	تحويل بنكي	Bank transfer	BANK			/assets/payments/bank.svg			f	t	t	4	t	\N	\N	1000000.0000	50.0000
\.


--
-- Data for Name: Permission; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."Permission" (id, key, "group") FROM stdin;
cmxg0z41x0000c4w4an1x7ix1	dashboard.view	dashboard
cmxg0z4370001c4w4uh7wuxb8	clients.view	clients
cmxg0z43i0002c4w4xxvgcw91	clients.create	clients
cmxg0z43s0003c4w4yn9lgt5b	clients.update	clients
cmxg0z4420004c4w4y58fznan	clients.status	clients
cmxg0z44b0005c4w44u63j2vq	clients.notify	clients
cmxg0z44k0006c4w4atapq54x	clients.reset_password	clients
cmxg0z44u0007c4w4kptyypzk	accounts.create	clients
cmxg0z4530008c4w476ggqkfl	transactions.view	finance
cmxg0z45e0009c4w4is0oc7y5	transactions.create	finance
cmxg0z45o000ac4w4abimyvwj	transactions.approve	finance
cmxg0z45y000bc4w44mqwo8rg	transactions.reverse	finance
cmxg0z466000cc4w49bck2cvb	documents.view	finance
cmxg0z46e000dc4w49z7xk4kr	statements.export	finance
cmxg0z46o000ec4w49fwb90u8	requests.view	requests
cmxg0z471000fc4w4bm3n2hnz	requests.review	requests
cmxg0z47b000gc4w4orkcw1qf	requests.complete	requests
cmxg0z47k000hc4w4qdihz2mw	cms.view	content
cmxg0z47t000ic4w4f099uqoc	cms.edit	content
cmxg0z483000jc4w4eofsv0bf	cms.publish	content
cmxg0z48d000kc4w4f421gmqq	messages.view	content
cmxg0z48m000lc4w425fisn07	messages.manage	content
cmxg0z48v000mc4w45kyxdfrp	staff.view	administration
cmxg0z497000nc4w45bfuw636	staff.manage	administration
cmxg0z49i000oc4w46d28khe3	roles.manage	administration
cmxg0z49r000pc4w4inkx815x	audit.view	administration
cmxg0z4a1000qc4w4ef1bm2ef	security.view	administration
cmxg0z4ab000rc4w43c26bu9c	settings.manage	administration
\.


--
-- Data for Name: Platform; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."Platform" (id, slug, "nameAr", "nameEn", "descAr", "descEn", "featuresAr", "featuresEn", "imageUrl", url, availability, "isIntegrated", "sortOrder", "isActive") FROM stdin;
cmxg0z4k1001kc4w4h9qbd84u	tradingview	TradingView	TradingView	منصة رسوم بيانية وتحليل شائعة على الويب والهاتف.	A popular charting and analysis platform on web and mobile.	{"رسوم بيانية متقدمة","مؤشرات فنية","تنبيهات الأسعار"}	{"Advanced charts","Technical indicators","Price alerts"}	/assets/platforms/tradingview.svg	https://www.tradingview.com/	COMING_SOON	f	0	t
cmxg0z4k1001lc4w44d4h3f5y	mt4	MetaTrader 4	MetaTrader 4	منصة تداول معروفة للكمبيوتر والهاتف.	A well-known trading platform for desktop and mobile.	{"تداول آلي","أدوات تحليل","تطبيق للهاتف"}	{"Automated trading","Analysis tools","Mobile app"}	/assets/platforms/mt4.svg	https://www.metatrader4.com/	COMING_SOON	f	1	t
cmxg0z4k1001mc4w4vgsfhw8y	mt5	MetaTrader 5	MetaTrader 5	الجيل الأحدث من MetaTrader بأطر زمنية وأدوات أكثر.	The newer MetaTrader generation with more timeframes and tools.	{"أطر زمنية إضافية","تقويم اقتصادي","عمق السوق"}	{"More timeframes","Economic calendar","Market depth"}	/assets/platforms/mt5.svg	https://www.metatrader5.com/	COMING_SOON	f	2	t
\.


--
-- Data for Name: Product; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."Product" (id, slug, icon, "imageUrl", "nameAr", "nameEn", "shortAr", "shortEn", "detailAr", "detailEn", availability, "sortOrder", "isActive") FROM stdin;
cmxg0z4jm001bc4w483hbp44b	forex	/assets/products/forex.svg	\N	الفوركس	Forex	تداول أزواج العملات الرئيسية والثانوية.	Trade major and minor currency pairs.	سوق العملات الأجنبية هو أكبر سوق مالي في العالم من حيث حجم التداول. يتم التداول على أزواج مثل EUR/USD وGBP/USD، ويتأثر السعر بالبيانات الاقتصادية وقرارات البنوك المركزية والأحداث العالمية.	The foreign exchange market is the largest financial market in the world by volume. Pairs such as EUR/USD and GBP/USD are traded, and prices react to economic data, central bank decisions and world events.	COMING_SOON	0	t
cmxg0z4jm001cc4w4go0qzbis	indices	/assets/products/indices.svg	\N	المؤشرات	Indices	تعرّض لأداء مجموعة من الأسهم في صفقة واحدة.	Exposure to a basket of shares in one position.	تقيس المؤشرات أداء مجموعة من الأسهم في سوق أو قطاع معين، مثل مؤشرات الأسواق الأمريكية والأوروبية والآسيوية الكبرى.	Indices measure the performance of a group of shares in a market or sector, such as the major US, European and Asian benchmarks.	COMING_SOON	1	t
cmxg0z4jm001dc4w4n1yrvqni	commodities	/assets/products/commodities.svg	\N	السلع	Commodities	الطاقة والمعادن والسلع الزراعية.	Energy, metals and agricultural goods.	تشمل السلع المنتجات الأساسية مثل الطاقة والمعادن والمنتجات الزراعية، وتتأثر أسعارها بالعرض والطلب العالميين.	Commodities include raw goods such as energy, metals and agricultural products, priced by global supply and demand.	COMING_SOON	2	t
cmxg0z4jm001ec4w4wogh8yu7	metals	/assets/products/metals.svg	\N	الذهب والفضة	Gold and silver	المعادن الثمينة كملاذ تقليدي.	Precious metals, a traditional safe haven.	يُنظر إلى الذهب والفضة تقليديًا كأدوات للتحوط في فترات عدم اليقين، وتتأثر أسعارهما بالدولار وأسعار الفائدة.	Gold and silver are traditionally seen as hedges in uncertain times; their prices respond to the US dollar and interest rates.	COMING_SOON	3	t
cmxg0z4jm001fc4w4ifv8oizy	oil	/assets/products/oil.svg	\N	النفط	Oil	خام برنت وغرب تكساس الوسيط.	Brent and WTI crude.	يُعد النفط من أكثر السلع تداولًا، وتتأثر أسعاره بقرارات الإنتاج والمخزونات والأوضاع الجيوسياسية.	Oil is among the most traded commodities; prices respond to output decisions, inventories and geopolitics.	COMING_SOON	4	t
cmxg0z4jm001gc4w478z9jgsc	stocks	/assets/products/stocks.svg	\N	الأسهم	Stocks	أسهم شركات عالمية كبرى.	Shares of major global companies.	تمثل الأسهم حصصًا في الشركات المدرجة، وتتأثر أسعارها بنتائج الشركات والقطاع والاقتصاد.	Shares represent stakes in listed companies; prices follow company results, the sector and the economy.	COMING_SOON	5	t
cmxg0z4jm001hc4w43xc9y5vd	etfs	/assets/products/etfs.svg	\N	صناديق المؤشرات المتداولة	ETFs	سلال متنوعة من الأصول في أداة واحدة.	Diversified baskets in a single instrument.	صناديق المؤشرات المتداولة تتبع مؤشرًا أو قطاعًا أو سلعة، وتُتداول مثل الأسهم.	Exchange-traded funds track an index, sector or commodity and trade like shares.	COMING_SOON	6	t
cmxg0z4jm001ic4w4ks9j9ds5	crypto	/assets/products/crypto.svg	\N	العملات الرقمية	Cryptocurrencies	أصول رقمية عالية التقلب.	Highly volatile digital assets.	العملات الرقمية أصول شديدة التقلب وقد لا تكون متاحة أو مسموحة في جميع الدول. تحقّق من القيود في بلدك.	Cryptocurrencies are very volatile and may not be available or permitted in every country. Check the rules where you live.	COMING_SOON	7	t
cmxg0z4jm001jc4w4dx2eqdr9	options-cfds	/assets/products/options.svg	\N	عقود الفروقات للخيارات	Options CFDs	عقود فروقات مبنية على الخيارات.	CFDs based on options.	عقود الفروقات على الخيارات منتجات معقدة تتطلب فهمًا جيدًا للمخاطر قبل استخدامها.	Options CFDs are complex products that require a good understanding of the risks before use.	COMING_SOON	8	t
\.


--
-- Data for Name: Promotion; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."Promotion" (id, "titleAr", "titleEn", "descAr", "descEn", "termsAr", "termsEn", "imageUrl", "bonusPercent", "ctaUrl", "startsAt", "endsAt", "isActive", "isAuthorized", "sortOrder") FROM stdin;
\.


--
-- Data for Name: RequestEvent; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."RequestEvent" (id, "depositRequestId", "withdrawalRequestId", "actorId", "actorRole", "fromStatus", "toStatus", note, "createdAt") FROM stdin;
cmxg4rsft002spl650pcwoucm	cmxg4rsfe002qpl654rpxd2se	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 12:55:01.049
cmxg4rspm002xpl65ykmfkmsr	cmxg4rsfe002qpl654rpxd2se	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 12:55:01.402
cmxg4rst50032pl65gay1fwnv	cmxg4rsfe002qpl654rpxd2se	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 12:55:01.529
cmxg4rsz8003dpl65ox4j1qo7	cmxg4rsfe002qpl654rpxd2se	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	APPROVED	COMPLETED	Ledger entry posted (cmxg4rsx10037pl65wpy7257a)	2026-12-09 12:55:01.748
cmxg4sd3l005ypl65j26z4zbo	cmxg4sd3h005wpl65loewayb1	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 12:55:27.825
cmxg4sd6f0063pl655sp04ro9	cmxg4sd3h005wpl65loewayb1	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 12:55:27.928
cmxg4sd7i0068pl65pxnm58kc	cmxg4sd3h005wpl65loewayb1	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 12:55:27.966
cmxg4tk22002upl5jxot9g7hb	cmxg4tk1x002spl5jjs56c8yu	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 12:56:23.499
cmxg4tk6u002zpl5j9f2khau8	cmxg4tk1x002spl5jjs56c8yu	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 12:56:23.671
cmxg4tk8t0034pl5jessx1nl4	cmxg4tk1x002spl5jjs56c8yu	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 12:56:23.741
cmxg4uh8j001kpl5w8zypd7o0	cmxg4uh8c001ipl5wp2rczfdz	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 12:57:06.499
cmxg4uhe5001ppl5wixv9er32	cmxg4uh8c001ipl5wp2rczfdz	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 12:57:06.702
cmxg4uhfo001upl5wpzhashzg	cmxg4uh8c001ipl5wp2rczfdz	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 12:57:06.757
cmxg4v7oo002upl5jfsjb4vba	cmxg4v7oj002spl5j73978ndd	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 12:57:40.776
cmxg4v7sj002zpl5j0ujq0pfv	cmxg4v7oj002spl5j73978ndd	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 12:57:40.915
cmxg4v7tq0034pl5jakehdu8j	cmxg4v7oj002spl5j73978ndd	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 12:57:40.959
cmxg4v7wf003fpl5jk1bz3m8v	cmxg4v7oj002spl5j73978ndd	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	APPROVED	COMPLETED	Ledger entry posted (cmxg4v7vb0039pl5j0hpt913s)	2026-12-09 12:57:41.056
cmxg4vv3y002upl5jroobl7uu	cmxg4vv3v002spl5j8nmemtf2	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 12:58:11.134
cmxg4vv6w002zpl5j063ezgal	cmxg4vv3v002spl5j8nmemtf2	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 12:58:11.24
cmxg4vv8e0034pl5jab228swo	cmxg4vv3v002spl5j8nmemtf2	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 12:58:11.295
cmxg4vvc1003fpl5j8gkz1y3r	cmxg4vv3v002spl5j8nmemtf2	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	APPROVED	COMPLETED	Ledger entry posted (cmxg4vva40039pl5jbprigbve)	2026-12-09 12:58:11.425
cmxg4wnlx002upl5jejdnp63o	cmxg4wnlo002spl5j8uuevvpb	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 12:58:48.069
cmxg4wns9002zpl5j605n3l43	cmxg4wnlo002spl5j8uuevvpb	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 12:58:48.298
cmxg4wnuc0034pl5jcsjgmce8	cmxg4wnlo002spl5j8uuevvpb	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 12:58:48.372
cmxg4wnyu003fpl5jgn5bhywv	cmxg4wnlo002spl5j8uuevvpb	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	APPROVED	COMPLETED	Ledger entry posted (cmxg4wnx30039pl5jzv014006)	2026-12-09 12:58:48.534
cmxg4xejx002upl5wjcugg47n	cmxg4xejm002spl5wq5im6t4o	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 12:59:22.989
cmxg4xeom002zpl5wconythwo	cmxg4xejm002spl5wq5im6t4o	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 12:59:23.158
cmxg4xeqc0034pl5wrsc6d40o	cmxg4xejm002spl5wq5im6t4o	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 12:59:23.22
cmxg4xeu9003fpl5wbgzncuhq	cmxg4xejm002spl5wq5im6t4o	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	APPROVED	COMPLETED	Ledger entry posted (cmxg4xesk0039pl5wnoft2uqi)	2026-12-09 12:59:23.362
cmxg4y0fi002upl5jvamduqmi	cmxg4y0fc002spl5jjnozx9g5	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 12:59:51.343
cmxg4y0ny002zpl5j6efw9i8k	cmxg4y0fc002spl5jjnozx9g5	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 12:59:51.646
cmxg4y0qa0034pl5jbhqeatk5	cmxg4y0fc002spl5jjnozx9g5	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 12:59:51.731
cmxg4y0ul003fpl5jpyejs5n6	cmxg4y0fc002spl5jjnozx9g5	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	APPROVED	COMPLETED	Ledger entry posted (cmxg4y0t00039pl5j1hy4y03l)	2026-12-09 12:59:51.885
cmxg5d6xw002upn66ga11loxm	cmxg5d6xt002spn664s8k5pmx	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 13:11:39.621
cmxg5d70s002zpn66086e5vdb	cmxg5d6xt002spn664s8k5pmx	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 13:11:39.724
cmxg5d71z0034pn66bmo7mbvt	cmxg5d6xt002spn664s8k5pmx	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 13:11:39.767
cmxg5d73u003fpn662nhce29d	cmxg5d6xt002spn664s8k5pmx	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	APPROVED	COMPLETED	Ledger entry posted (cmxg5d7320039pn66onnwdpay)	2026-12-09 13:11:39.834
cmxg5jhyl002mpn5678521xng	cmxg5jhyj002kpn56gbd3ta76	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 13:16:33.838
cmxg5ji1h002rpn56z5332s8l	cmxg5jhyj002kpn56gbd3ta76	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 13:16:33.941
cmxg5ji2b002wpn5693q0prtv	cmxg5jhyj002kpn56gbd3ta76	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 13:16:33.971
cmxg5ji460037pn56spsddzed	cmxg5jhyj002kpn56gbd3ta76	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	APPROVED	COMPLETED	Ledger entry posted (cmxg5ji3f0031pn5627btv4rt)	2026-12-09 13:16:34.039
cmxg5jsv4002mpn56g1h2moze	cmxg5jsv2002kpn56xahszo7b	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 13:16:47.968
cmxg5jsy5002rpn56gdt39ym2	cmxg5jsv2002kpn56xahszo7b	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 13:16:48.077
cmxg5jsyz002wpn56bqgzy5ji	cmxg5jsv2002kpn56xahszo7b	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 13:16:48.108
cmxg5jt0n0037pn56z1uoa71m	cmxg5jsv2002kpn56xahszo7b	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	APPROVED	COMPLETED	Ledger entry posted (cmxg5jt010031pn563ona3fkq)	2026-12-09 13:16:48.167
cmxgm779l002mo06wu8g49gdb	cmxgm779b002ko06w7xjivupm	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 21:02:53.577
cmxgm77eu002ro06wvaskbw6c	cmxgm779b002ko06w7xjivupm	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 21:02:53.767
cmxgm77go002wo06wgi296nch	cmxgm779b002ko06w7xjivupm	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 21:02:53.832
cmxgm77jw0037o06wxkbs8t6r	cmxgm779b002ko06w7xjivupm	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	APPROVED	COMPLETED	Ledger entry posted (cmxgm77io0031o06wylrudlek)	2026-12-09 21:02:53.949
cmxgm9v3f002mo069x0fd7zjh	cmxgm9v3a002ko069280ebb56	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	PENDING	api-test	2026-12-09 21:04:57.772
cmxgm9v9i002ro0695pjbxuam	cmxgm9v3a002ko069280ebb56	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-09 21:04:57.99
cmxgm9vbe002wo069tfyrf8mc	cmxgm9v3a002ko069280ebb56	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-09 21:04:58.059
cmxgm9vew0037o069c8lethy5	cmxgm9v3a002ko069280ebb56	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	APPROVED	COMPLETED	Ledger entry posted (cmxgm9vde0031o069w3lj68m5)	2026-12-09 21:04:58.185
cmxhyxlck002oqc6leisg9iio	cmxhyxla4002kqc6lyvyry2w5	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	AWAITING_VERIFICATION	api-test	2026-12-10 19:47:06.452
cmxhzibec0031qc6loawqnj6i	cmxhzibdi002xqc6lejf9c05m	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	AWAITING_VERIFICATION	test · Ref: EXT-1	2026-12-10 20:03:13.332
cmxhzibxm003aqc6l1cx7i16b	cmxhzibdi002xqc6lejf9c05m	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	AWAITING_VERIFICATION	PENDING	Email verification passed	2026-12-10 20:03:14.026
cmxhzicfv003nqc6lnuz5gmo0	cmxhzicfl003jqc6l4tvsl85p	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	AWAITING_VERIFICATION	\N	2026-12-10 20:03:14.684
cmxhzicl9003qqc6ldo21w2g4	cmxhzicfl003jqc6l4tvsl85p	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	AWAITING_VERIFICATION	PENDING	Email verification passed	2026-12-10 20:03:14.878
cmxhzif1l004rqc6llti9drhp	cmxhzif1d004nqc6lbow9exfw	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	AWAITING_VERIFICATION	\N	2026-12-10 20:03:18.057
cmxhzif5e004uqc6ljodsao9n	cmxhzif1d004nqc6lbow9exfw	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	AWAITING_VERIFICATION	CANCELLED	\N	2026-12-10 20:03:18.195
cmxhzjy4i0009qc5jqnyndtbd	cmxhzjy440005qc5j0js63lym	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	AWAITING_VERIFICATION	test · Ref: EXT-1	2026-12-10 20:04:29.442
cmxhzjyg3000iqc5j3liilskd	cmxhzjy440005qc5j0js63lym	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	AWAITING_VERIFICATION	PENDING	Email verification passed	2026-12-10 20:04:29.86
cmxhzjywz000vqc5j402u871h	cmxhzjywp000rqc5jwnovwa8q	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	AWAITING_VERIFICATION	\N	2026-12-10 20:04:30.468
cmxhzjz0r000yqc5jlkm716sj	cmxhzjywp000rqc5jwnovwa8q	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	AWAITING_VERIFICATION	PENDING	Email verification passed	2026-12-10 20:04:30.603
cmxhzk0dh001zqc5j7663tnye	cmxhzk0db001vqc5jhqok407s	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	AWAITING_VERIFICATION	\N	2026-12-10 20:04:32.357
cmxhzk0hr0022qc5j0n0txtbq	cmxhzk0db001vqc5jhqok407s	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	AWAITING_VERIFICATION	CANCELLED	\N	2026-12-10 20:04:32.512
cmxhzk52g004sqc5jz6vkzge0	cmxhzk524004oqc5j4hsaarie	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	AWAITING_VERIFICATION	api-test	2026-12-10 20:04:38.44
cmxhzm0y00009qc56fimwoud6	cmxhzm0xn0005qc566hii1p3j	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	AWAITING_VERIFICATION	test · Ref: EXT-1	2026-12-10 20:06:06.408
cmxhzm18y000iqc56feaori0l	cmxhzm0xn0005qc566hii1p3j	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	AWAITING_VERIFICATION	PENDING	Email verification passed	2026-12-10 20:06:06.803
cmxhzm1pl000vqc56jkgrpz5q	cmxhzm1pf000rqc56q8lzi8at	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	AWAITING_VERIFICATION	\N	2026-12-10 20:06:07.402
cmxhzm1t6000yqc56unght0zn	cmxhzm1pf000rqc56q8lzi8at	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	AWAITING_VERIFICATION	PENDING	Email verification passed	2026-12-10 20:06:07.531
cmxhzm2yc001zqc562kpe7ivl	cmxhzm2y2001vqc56bdwe7uwy	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	AWAITING_VERIFICATION	\N	2026-12-10 20:06:09.012
cmxhzm31y0022qc56teo23igm	cmxhzm2y2001vqc56bdwe7uwy	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	AWAITING_VERIFICATION	CANCELLED	\N	2026-12-10 20:06:09.142
cmxhzm7zl004sqc569s618rk9	cmxhzm7zb004oqc56dxwrt497	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	\N	AWAITING_VERIFICATION	api-test	2026-12-10 20:06:15.538
cmxhzm84m004vqc56p05uhad1	cmxhzm7zb004oqc56dxwrt497	\N	cmxg0z7h3000bc49gc5bu0t6r	CLIENT	AWAITING_VERIFICATION	PENDING	Email verification passed	2026-12-10 20:06:15.718
cmxhzm8730050qc56bdcusszw	cmxhzm7zb004oqc56dxwrt497	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	PENDING	UNDER_REVIEW	\N	2026-12-10 20:06:15.808
cmxhzm8840055qc56kquczj14	cmxhzm7zb004oqc56dxwrt497	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	UNDER_REVIEW	APPROVED	\N	2026-12-10 20:06:15.845
cmxhzm89w005gqc56b70ilq5r	cmxhzm7zb004oqc56dxwrt497	\N	cmxg0z7gn0005c49gp98srwvt	FINANCE_MANAGER	APPROVED	COMPLETED	Ledger entry posted (cmxhzm897005aqc5651x4i6rf)	2026-12-10 20:06:15.908
\.


--
-- Data for Name: Role; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."Role" (id, key, "nameEn", "nameAr", "isSystem", "isStaff") FROM stdin;
cmxg0z4ax000sc4w4kec1idmw	SUPER_ADMIN	Super Admin	المدير العام	t	t
cmxg0z4bk000tc4w45nqxw9kw	ADMIN	Admin	مدير	t	t
cmxg0z4bz000uc4w4u0vl71hi	FINANCE_MANAGER	Finance Manager	مدير مالي	t	t
cmxg0z4cd000vc4w4mez6k8ib	SUPPORT_AGENT	Support Agent	موظف دعم	t	t
cmxg0z4cr000wc4w4n5h475j8	CONTENT_MANAGER	Content Manager	مدير المحتوى	t	t
cmxg0z4d5000xc4w49fcq41jc	CLIENT	Client	عميل	t	f
\.


--
-- Data for Name: RolePermission; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."RolePermission" ("roleId", "permissionId") FROM stdin;
cmxg0z4ax000sc4w4kec1idmw	cmxg0z41x0000c4w4an1x7ix1
cmxg0z4ax000sc4w4kec1idmw	cmxg0z4370001c4w4uh7wuxb8
cmxg0z4ax000sc4w4kec1idmw	cmxg0z43i0002c4w4xxvgcw91
cmxg0z4ax000sc4w4kec1idmw	cmxg0z43s0003c4w4yn9lgt5b
cmxg0z4ax000sc4w4kec1idmw	cmxg0z4420004c4w4y58fznan
cmxg0z4ax000sc4w4kec1idmw	cmxg0z44b0005c4w44u63j2vq
cmxg0z4ax000sc4w4kec1idmw	cmxg0z44k0006c4w4atapq54x
cmxg0z4ax000sc4w4kec1idmw	cmxg0z44u0007c4w4kptyypzk
cmxg0z4ax000sc4w4kec1idmw	cmxg0z4530008c4w476ggqkfl
cmxg0z4ax000sc4w4kec1idmw	cmxg0z45e0009c4w4is0oc7y5
cmxg0z4ax000sc4w4kec1idmw	cmxg0z45o000ac4w4abimyvwj
cmxg0z4ax000sc4w4kec1idmw	cmxg0z45y000bc4w44mqwo8rg
cmxg0z4ax000sc4w4kec1idmw	cmxg0z466000cc4w49bck2cvb
cmxg0z4ax000sc4w4kec1idmw	cmxg0z46e000dc4w49z7xk4kr
cmxg0z4ax000sc4w4kec1idmw	cmxg0z46o000ec4w49fwb90u8
cmxg0z4ax000sc4w4kec1idmw	cmxg0z471000fc4w4bm3n2hnz
cmxg0z4ax000sc4w4kec1idmw	cmxg0z47b000gc4w4orkcw1qf
cmxg0z4ax000sc4w4kec1idmw	cmxg0z47k000hc4w4qdihz2mw
cmxg0z4ax000sc4w4kec1idmw	cmxg0z47t000ic4w4f099uqoc
cmxg0z4ax000sc4w4kec1idmw	cmxg0z483000jc4w4eofsv0bf
cmxg0z4ax000sc4w4kec1idmw	cmxg0z48d000kc4w4f421gmqq
cmxg0z4ax000sc4w4kec1idmw	cmxg0z48m000lc4w425fisn07
cmxg0z4ax000sc4w4kec1idmw	cmxg0z48v000mc4w45kyxdfrp
cmxg0z4ax000sc4w4kec1idmw	cmxg0z497000nc4w45bfuw636
cmxg0z4ax000sc4w4kec1idmw	cmxg0z49i000oc4w46d28khe3
cmxg0z4ax000sc4w4kec1idmw	cmxg0z49r000pc4w4inkx815x
cmxg0z4ax000sc4w4kec1idmw	cmxg0z4a1000qc4w4ef1bm2ef
cmxg0z4ax000sc4w4kec1idmw	cmxg0z4ab000rc4w43c26bu9c
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z41x0000c4w4an1x7ix1
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z4370001c4w4uh7wuxb8
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z43i0002c4w4xxvgcw91
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z43s0003c4w4yn9lgt5b
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z4420004c4w4y58fznan
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z44b0005c4w44u63j2vq
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z44k0006c4w4atapq54x
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z44u0007c4w4kptyypzk
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z4530008c4w476ggqkfl
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z45e0009c4w4is0oc7y5
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z45o000ac4w4abimyvwj
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z45y000bc4w44mqwo8rg
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z466000cc4w49bck2cvb
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z46e000dc4w49z7xk4kr
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z46o000ec4w49fwb90u8
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z471000fc4w4bm3n2hnz
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z47b000gc4w4orkcw1qf
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z47k000hc4w4qdihz2mw
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z47t000ic4w4f099uqoc
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z483000jc4w4eofsv0bf
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z48d000kc4w4f421gmqq
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z48m000lc4w425fisn07
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z48v000mc4w45kyxdfrp
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z497000nc4w45bfuw636
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z49r000pc4w4inkx815x
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z4a1000qc4w4ef1bm2ef
cmxg0z4bk000tc4w45nqxw9kw	cmxg0z4ab000rc4w43c26bu9c
cmxg0z4bz000uc4w4u0vl71hi	cmxg0z41x0000c4w4an1x7ix1
cmxg0z4bz000uc4w4u0vl71hi	cmxg0z4370001c4w4uh7wuxb8
cmxg0z4bz000uc4w4u0vl71hi	cmxg0z44b0005c4w44u63j2vq
cmxg0z4bz000uc4w4u0vl71hi	cmxg0z4530008c4w476ggqkfl
cmxg0z4bz000uc4w4u0vl71hi	cmxg0z45e0009c4w4is0oc7y5
cmxg0z4bz000uc4w4u0vl71hi	cmxg0z45o000ac4w4abimyvwj
cmxg0z4bz000uc4w4u0vl71hi	cmxg0z45y000bc4w44mqwo8rg
cmxg0z4bz000uc4w4u0vl71hi	cmxg0z466000cc4w49bck2cvb
cmxg0z4bz000uc4w4u0vl71hi	cmxg0z46e000dc4w49z7xk4kr
cmxg0z4bz000uc4w4u0vl71hi	cmxg0z46o000ec4w49fwb90u8
cmxg0z4bz000uc4w4u0vl71hi	cmxg0z471000fc4w4bm3n2hnz
cmxg0z4bz000uc4w4u0vl71hi	cmxg0z47b000gc4w4orkcw1qf
cmxg0z4cd000vc4w4mez6k8ib	cmxg0z41x0000c4w4an1x7ix1
cmxg0z4cd000vc4w4mez6k8ib	cmxg0z4370001c4w4uh7wuxb8
cmxg0z4cd000vc4w4mez6k8ib	cmxg0z44b0005c4w44u63j2vq
cmxg0z4cd000vc4w4mez6k8ib	cmxg0z44k0006c4w4atapq54x
cmxg0z4cd000vc4w4mez6k8ib	cmxg0z46o000ec4w49fwb90u8
cmxg0z4cd000vc4w4mez6k8ib	cmxg0z48d000kc4w4f421gmqq
cmxg0z4cd000vc4w4mez6k8ib	cmxg0z48m000lc4w425fisn07
cmxg0z4cr000wc4w4n5h475j8	cmxg0z47k000hc4w4qdihz2mw
cmxg0z4cr000wc4w4n5h475j8	cmxg0z47t000ic4w4f099uqoc
cmxg0z4cr000wc4w4n5h475j8	cmxg0z483000jc4w4eofsv0bf
cmxg0z4cr000wc4w4n5h475j8	cmxg0z48d000kc4w4f421gmqq
\.


--
-- Data for Name: SecurityEvent; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."SecurityEvent" (id, "userId", email, type, ip, "userAgent", meta, "createdAt") FROM stdin;
cmxg4rci70003pl65ugck4yej	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:54:40.399
cmxg4rcn40007pl65upyx4cu2	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:54:40.576
cmxg4rcpn000bpl65tj92lp7b	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:54:40.667
cmxg4rcry000hpl658xjd2iqs	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:54:40.75
cmxg4rcs7000jpl65jufjw7do	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:54:40.699
cmxg4rct4000npl65m3g9n6xb	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:54:40.792
cmxg4rcta000ppl650xa7q425	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:54:40.798
cmxg4rcur000rpl65bin1ibvq	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:54:40.851
cmxg4rcw0000tpl65ct9m9gfj	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:54:40.896
cmxg4rcw4000vpl651uon8rla	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:54:40.9
cmxg4rdt0000xpl65cp09t7hi	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:54:42.084
cmxg4rdxl000zpl6504h5645l	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:54:42.249
cmxg4rez40014pl65kclkihf7	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:54:43.6
cmxg4rf960016pl650kptg3qq	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:54:43.962
cmxg4rfei0018pl65745kbvju	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:54:44.154
cmxg4rfjb001apl65360g17y2	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:54:44.327
cmxg4rfnm001cpl65o8et4403	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:54:44.482
cmxg4rfr3001epl65pfrxzj5s	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-09 12:54:44.608
cmxg4rfry001ipl65goiijsf4	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:54:44.638
cmxg4rfvi001kpl65jeia0dkr	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 12:54:44.766
cmxg4rjkp001ppl65jt5a5s4d	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:54:49.561
cmxg4s529003mpl65u6w1p7gc	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:55:17.409
cmxg4s53d003qpl65c40ygtt6	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:55:17.45
cmxg4s55l003upl653xoqnjkq	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:55:17.528
cmxg4s56j003wpl65qof2e3ke	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:55:17.564
cmxg4s585003ypl65e0fzfbp7	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:55:17.621
cmxg4s5g20044pl65drd2ctrs	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:55:17.907
cmxg4s5g80046pl6578rnj8xe	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:55:17.912
cmxg4s5hi004apl65qx8c6dep	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:55:17.958
cmxg4s5ho004cpl651t1ovn28	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:55:17.964
cmxg4s5j7004epl65gdlpc8f0	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:55:18.019
cmxg4s64g004gpl65n68iy913	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:55:18.785
cmxg4s66p004ipl654av0dobr	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:55:18.865
cmxg4s6tg004npl65sg2m3lfm	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:55:19.684
cmxg4s6uz004ppl65m9wyow5j	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-09 12:55:19.739
cmxg4s6ym004rpl65db2ufvge	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:55:19.87
cmxg4s70u004tpl65npdqtnnm	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:55:19.95
cmxg4s737004vpl65acfz6cmv	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:55:20.036
cmxg4t91y0003pl5jim4e0bcy	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:56:09.238
cmxg4t99g0007pl5j2jmmbj54	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:56:09.508
cmxg4t9c9000bpl5j1hirxkoo	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:56:09.609
cmxg4t9dz000jpl5j5a5zhhoq	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:56:09.671
cmxg4t9dt000hpl5jg7qgksbp	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:56:09.665
cmxg4t9e1000lpl5jf4am9fgr	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:56:09.673
cmxg4t9g7000ppl5javlxpsyb	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:56:09.751
cmxg4t9g8000rpl5jkea47lja	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:56:09.753
cmxg4t9gd000tpl5jz0feiq7f	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:56:09.757
cmxg4t9ik000vpl5js5pszrjk	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:56:09.836
cmxg4taqm000xpl5j48rewk2t	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:56:11.422
cmxg4tavt000zpl5jrv26535w	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:56:11.609
cmxg4tbti0014pl5jpg4vopbh	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:56:12.822
cmxg4tbvq0016pl5jbhq3dt7p	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-09 12:56:12.902
cmxg4tbzc0018pl5jjtmsmkpu	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:56:13.033
cmxg4tc1z001apl5jt83g5rlr	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-09 12:56:13.128
cmxg4tc2e001epl5j9es20yr8	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:56:13.142
cmxg4tc4n001gpl5jrjx9pv4l	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 12:56:13.223
cmxg4tc7f001ipl5jgk406eys	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 12:56:13.324
cmxg4tc9m001kpl5jblrc7rn9	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 12:56:13.402
cmxg4tcc9001mpl5j5ni904on	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 12:56:13.497
cmxg4td54001rpl5jvsd6nnpc	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:56:14.536
cmxg4uej50003pl5wq1zy4g9g	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:57:02.993
cmxg4uekv0007pl5w6x5x4fbr	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:57:03.055
cmxg4uenx000bpl5wxz3t5g8g	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:57:03.165
cmxg4ueph000fpl5waz58wtsv	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:57:03.221
cmxg4ues6000hpl5wjhlux6p7	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:57:03.318
cmxg4uesy000jpl5wnhr4uzvq	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:57:03.346
cmxg4ueu5000npl5wvbglaxve	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:57:03.388
cmxg4uevy000rpl5wrf914pib	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:57:03.454
cmxg4uey5000tpl5wli6o30rw	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:57:03.533
cmxg4uezd000vpl5whc5pzcgf	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:57:03.577
cmxg4v10c0003pl5jc2yoia4l	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:57:32.124
cmxg4v1190007pl5jtdy1cuuy	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:57:32.157
cmxg4v13k0009pl5jyhetdcsy	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:57:32.24
cmxg4v16c000dpl5jdptkrtaj	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:57:32.34
cmxg4v17s000hpl5jfrjen5p4	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:57:32.392
cmxg4v19g000npl5j2tvfwke8	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:57:32.452
cmxg4v19f000lpl5jdpw330ky	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:57:32.451
cmxg4v1ar000rpl5j5enqfix4	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:57:32.499
cmxg4v1bq000tpl5jfp6ljou9	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:57:32.534
cmxg4v1c3000vpl5johp0s6u6	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:57:32.547
cmxg4v1yg000xpl5jb0lo1nvg	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:57:33.352
cmxg4v21k000zpl5j0cy40nvv	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:57:33.464
cmxg4v2qt0014pl5ji7f51b9d	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:57:34.374
cmxg4v2t00016pl5jge2jelbn	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-09 12:57:34.452
cmxg4v2v90018pl5jfslwp3tr	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:57:34.534
cmxg4v2x2001apl5j6unqe9hp	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:57:34.598
cmxg4v2ys001cpl5jlqcvmu2m	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:57:34.66
cmxg4v30j001epl5j1mbyw7hb	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:57:34.724
cmxg4v32g001gpl5jiyc4qej3	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-09 12:57:34.792
cmxg4v32s001kpl5jb2e24d1r	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:57:34.804
cmxg4v34e001mpl5jrxul9rwc	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 12:57:34.863
cmxg4v3mg001rpl5jdtv6hb9i	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:57:35.512
cmxg4vohn0005pl5jufmoeeqm	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:58:02.555
cmxg4vohp0007pl5joeednmwo	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:58:02.557
cmxg4vokf000hpl5j9tsj0fwm	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:58:02.655
cmxg4vokd000fpl5jbcilklme	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:58:02.653
cmxg4vol3000jpl5j5j59q6y0	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:58:02.638
cmxg4volc000lpl5j2b0sy5y4	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:58:02.688
cmxg4voml000ppl5j7g2zxipi	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:58:02.733
cmxg4von3000rpl5js71s7bny	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:58:02.751
cmxg4vong000tpl5j89dc7b51	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:58:02.764
cmxg4vooj000vpl5jbrrum1i1	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:58:02.803
cmxg4vp3w000xpl5jjsnqsfx7	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:03.356
cmxg4vp62000zpl5j5b6xo4dr	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:03.435
cmxg4vpur0014pl5jx4ynyspl	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:58:04.323
cmxg4vpwk0016pl5jz007msng	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:04.388
cmxg4vpyw0018pl5j65i3n4u7	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:04.473
cmxg4vq0l001apl5jda5k2r7b	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:04.533
cmxg4vq2l001cpl5jn6g6xfi8	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:04.605
cmxg4vq4a001epl5j2s0wto1x	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:04.666
cmxg4vq5w001gpl5jzyu5zzqe	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-09 12:58:04.724
cmxg4vq67001kpl5jm1bngmw4	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:04.735
cmxg4vq7n001mpl5jf3xuuayq	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 12:58:04.787
cmxg4vqqm001rpl5ja9qwesue	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:58:05.47
cmxg4wczt0003pl5jcusnfa6k	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:58:34.314
cmxg4wd5a0007pl5joowpjsdj	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:58:34.51
cmxg4wd80000bpl5jkto3nnne	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:58:34.608
cmxg4wd9k000dpl5jfm93nulf	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:58:34.664
cmxg4wd9v000hpl5jlaetpno0	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:58:34.675
cmxg4wda0000jpl5jliuxe8fs	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:58:34.68
cmxg4wdba000ppl5j06rcmxfb	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:58:34.726
cmxg4wdbf000rpl5j93f2g68r	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:58:34.731
cmxg4wdcq000tpl5jnx06qz20	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:58:34.778
cmxg4wdd4000vpl5jxo79qdlv	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:58:34.792
cmxg4wdwm000xpl5j9u5fgop0	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:35.494
cmxg4wdza000zpl5juqhnvl1b	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:35.59
cmxg4weoy0014pl5j1x2i424t	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:58:36.514
cmxg4wern0016pl5j8yychsb0	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:36.611
cmxg4weui0018pl5j5vprzi38	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:36.714
cmxg4wewr001apl5jg6exchx7	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:36.795
cmxg4weyi001cpl5jqkfl5m69	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:36.859
cmxg4wf0w001epl5japtx4ncq	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:36.944
cmxg4wf2j001gpl5jlrypaaw9	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-09 12:58:37.003
cmxg4wf2u001kpl5jehx2bt10	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:58:37.014
cmxg4wf4j001mpl5jm45qpjbx	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 12:58:37.076
cmxg4wfl9001rpl5j1ftcptds	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:58:37.677
cmxg4x7v80003pl5wb2278hg1	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:59:14.324
cmxg4x7y70007pl5wvcw5ygjd	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:59:14.431
cmxg4x7yg000bpl5wm5l6lk5q	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:59:14.44
cmxg4x7yo000dpl5wm4yv6q8m	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:59:14.448
cmxg4x7z4000jpl5wap9v0fq0	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:59:14.464
cmxg4x7z5000lpl5wq2tgfggg	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:59:14.466
cmxg4x80h000ppl5wfm9i1i15	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:59:14.513
cmxg4x81d000rpl5wgd0zn815	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:59:14.545
cmxg4x81o000vpl5wfci1yo72	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:59:14.556
cmxg4x81o000tpl5wif4srw68	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:59:14.556
cmxg4x8iu000xpl5wfq7h4k0g	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:15.175
cmxg4x8ls000zpl5wdl0xmmid	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:15.28
cmxg4x99g0014pl5w9o0n4h9t	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:59:16.132
cmxg4x9bv0016pl5wswengwv7	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:16.219
cmxg4x9eu0018pl5wt09u2r7y	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:16.326
cmxg4x9gs001apl5wdh68e36v	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:16.396
cmxg4x9if001cpl5wz5fp6785	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:16.455
cmxg4x9kd001epl5wvurk3j8z	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:16.526
cmxg4x9ly001gpl5wkuitjmjd	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-09 12:59:16.583
cmxg4x9ma001kpl5wkj26r7xx	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:16.594
cmxg4x9nl001mpl5wbc2dhsox	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 12:59:16.642
cmxg4xa4p001rpl5wwnxijni5	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:59:17.257
cmxg4xtb40005pl5ji8c9j928	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:59:42.112
cmxg4xtb70007pl5j5pzwjhwr	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:59:42.115
cmxg4xtev0009pl5jzrqm4qpf	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:59:42.247
cmxg4xtff000dpl5jzfn66zot	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:59:42.267
cmxg4xtgx000jpl5jv8833w0x	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:59:42.321
cmxg4xth1000lpl5jdudwma7o	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:59:42.326
cmxg4xthu000ppl5jx1whpgb3	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:59:42.354
cmxg4xtjf000rpl5j0x656y3z	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:59:42.411
cmxg4xu0r000xpl5jevnhbnvj	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:43.035
cmxg4xu67000zpl5jbybgexvi	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:43.232
cmxg4xuxn0018pl5js7e08ewv	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:44.219
cmxg4xv1b001apl5joepy9zhp	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:44.352
cmxg4xv4g001cpl5jkbisnoj1	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:44.464
cmxg4xvjd001epl5jfbo2c2sj	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:45.001
cmxg4xvku001gpl5jm8xcxonj	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-09 12:59:45.054
cmxg4xvl4001kpl5jpq3r2oos	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:45.065
cmxg4xvma001mpl5j6qrgz8ym	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 12:59:45.107
cmxg4xw4i001rpl5jr6jsnh1s	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 12:59:45.762
cmxg4xtji000tpl5j0ncj5tq0	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:59:42.415
cmxg4xtjk000vpl5jo5wu5lvk	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 12:59:42.417
cmxg4xutc0014pl5jez0hvjm2	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 12:59:44.064
cmxg4xuve0016pl5jieg80yvu	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-09 12:59:44.138
cmxg4zn1a0003pl56nozkk50s	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:01:07.295
cmxg52ig40003pl5wb35voc26	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:03:21.316
cmxg52wzv0007pl5w3a0vzxs2	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:03:40.171
cmxg539sx000bpl5w57vzdnsi	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:03:56.769
cmxg53gr9000fpl5w9301i4xw	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:04:05.781
cmxg53gv1000hpl5we7mswtkk	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:04:05.917
cmxg53p4n000lpl5w4p9tygne	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:04:16.631
cmxg53p7z000npl5wq2ui85wb	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:04:16.752
cmxg53xe7000rpl5wxk4aq4tl	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:04:27.344
cmxg53xhg000tpl5w2i2b1aqm	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:04:27.46
cmxg54a5s000xpl5wck1yxw5o	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:04:43.888
cmxg54l6l0011pl5wzwoy6mp5	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:04:58.173
cmxg54wah0015pl5wqsby1dj2	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:05:12.569
cmxg552wn0019pl5wkki62tfn	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:05:21.143
cmxg552zd001bpl5w0daadll9	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:05:21.241
cmxg55axr001fpl5wvhzbcytr	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:05:31.551
cmxg55b0n001hpl5wt3llpv57	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:05:31.655
cmxg55j7g001lpl5welz4c0yn	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:05:42.268
cmxg55jat001npl5wa73inp3r	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:05:42.39
cmxg5d29y0007pn66g6afbdfx	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:11:33.574
cmxg5d2a3000bpn6616n4eyc6	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:11:33.58
cmxg5d2a8000dpn66th0ess0y	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 13:11:33.585
cmxg5d2ag000fpn660v41nb2l	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:11:33.592
cmxg5d2av000lpn66rl4iif6i	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:11:33.607
cmxg5d2av000npn66fzcte1hu	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 13:11:33.608
cmxg5d2cb000ppn66cfh0kk9o	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:11:33.659
cmxg5d2cf000rpn66ajqc7tty	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:11:33.663
cmxg5d2ck000tpn66s6zr69cz	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:11:33.669
cmxg5d2ck000vpn66be7t7ope	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:11:33.669
cmxg5d2lq000xpn66jd2q2map	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:11:33.998
cmxg5d2nd000zpn66srf57oif	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:11:34.057
cmxg5d32b0014pn66zc755rvg	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:11:34.595
cmxg5d33n0016pn66360h7cwh	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-09 13:11:34.643
cmxg5d35m0018pn66r0zcdo5c	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:11:34.714
cmxg5d36r001apn66288vo3h3	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:11:34.756
cmxg5d37z001cpn66btrmbbux	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:11:34.799
cmxg5d39b001epn66yfof8ocz	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:11:34.848
cmxg5d3ar001gpn66qx7pzaex	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-09 13:11:34.899
cmxg5d3b5001kpn661w9tio3s	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:11:34.913
cmxg5d3c4001mpn66n3dco3cg	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 13:11:34.949
cmxg5d3n2001rpn66iq2p3vzh	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 13:11:35.342
cmxg5dld50003pn56u9gcinie	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:11:58.314
cmxg5dwn90007pn56bdfobour	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:12:12.933
cmxg5e7wl000bpn567cvd6fgq	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:12:27.525
cmxg5eejq000fpn56vxsqzuk7	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:12:36.134
cmxg5eepi000hpn56y1to7p8v	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:12:36.342
cmxg5endy000lpn56bju32pmi	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:12:47.59
cmxg5engq000npn56b59epi0v	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:12:47.69
cmxg5ewaf000rpn56s9yeazzm	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:12:59.127
cmxg5ewdn000tpn56u5gidvbc	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:12:59.243
cmxg5f9ky000xpn56u19fay0l	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:13:16.354
cmxg5fkh60011pn56p0xy7zdu	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:13:30.474
cmxg5fvgo0015pn565z6mxiig	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:13:44.712
cmxg5g22q0019pn56k7qv7dxh	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:13:53.283
cmxg5g25w001bpn56lnnkunn7	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:13:53.397
cmxg5gatz001fpn562ka7m0yz	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:14:04.631
cmxg5gax6001hpn561x6z61vz	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:14:04.746
cmxg5gjnq001lpn561q1l6v8c	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-09 13:14:16.07
cmxg5gjqq001npn560hr297sr	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:14:16.178
cmxg5jdx90005pn565trm051c	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 13:16:28.606
cmxg5jdxd0009pn56cbmpzw3d	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:16:28.609
cmxg5jdxg000bpn56dtwg1j07	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:16:28.612
cmxg5jdy1000fpn56pdnkdu6j	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:16:28.634
cmxg5jdz9000jpn562mg2wvgt	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:16:28.678
cmxg5jdza000lpn56hhou3sbb	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:16:28.678
cmxg5jdzp000ppn567pxd7y33	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:16:28.694
cmxg5jdzt000rpn56rsjaxp4y	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 13:16:28.698
cmxg5jdzy000tpn56yuljsb4f	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:16:28.702
cmxg5je06000vpn560e08x7w4	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:16:28.711
cmxg5jeb2000xpn56cmj6wfmp	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:29.102
cmxg5jecp000zpn5602v0hzxi	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:29.161
cmxg5jerh0014pn56qhjrpt17	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:16:29.693
cmxg5jesv0016pn56roionu8o	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:29.743
cmxg5jeuu0018pn56tlr0ea16	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:29.814
cmxg5jevu001apn56n3ici46v	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:29.85
cmxg5jexb001cpn56kjspozvq	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:29.903
cmxg5jeyb001epn56zgvncvh1	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:29.939
cmxg5jezg001gpn56ydb0u5zu	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-09 13:16:29.981
cmxg5jezr001kpn56z3vxeszg	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:29.991
cmxg5jf0n001mpn569jj6ep0g	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 13:16:30.023
cmxg5jfbq001rpn569sybw8v6	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 13:16:30.422
cmxg5joyo0005pn56qw0lw6n0	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:16:42.913
cmxg5joyp0007pn560nfy5my0	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 13:16:42.913
cmxg5jp0q000dpn5623gdqr0i	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:16:42.987
cmxg5jp0t000fpn56gp2ivcov	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:16:42.989
cmxg5jp1r000lpn566qy6r5bf	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:16:43.023
cmxg5jp1s000npn56gwyjgsl3	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 13:16:43.025
cmxg5jp1y000ppn56j5u8xuio	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:16:43.03
cmxg5jp22000rpn568d6wn1mp	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:16:43.018
cmxg5jp2d000tpn56og2v11j0	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:16:43.045
cmxg5jp2j000vpn5626gepkk4	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 13:16:43.051
cmxg5jpbg000xpn56ruw21ii3	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:43.373
cmxg5jpd1000zpn56gplgckw9	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:43.43
cmxg5jpph0014pn56yetuq3v8	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 13:16:43.878
cmxg5jprb0016pn566b86fgu6	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:43.943
cmxg5jpt60018pn56arb6s83m	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:44.011
cmxg5jpu9001apn56u1pv7l7a	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:44.05
cmxg5jpvk001cpn5645g5be5h	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:44.097
cmxg5jpwv001epn56jpr2qpug	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:44.143
cmxg5jpy5001gpn56iv27l073	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-09 13:16:44.19
cmxg5jpye001kpn56l5vi028a	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 13:16:44.198
cmxg5jpza001mpn56plqkzthf	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 13:16:44.23
cmxg5jq9c001rpn561k7fj610	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 13:16:44.592
cmxg5p0c0003epn564c6v6ph3	\N	alaaabonijim@gmail.com	LOGIN_FAILED	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	\N	2026-12-09 13:20:50.928
cmxg5r5fz003ipn56ycer33z4	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	\N	2026-12-09 13:22:30.863
cmxg5y8jb003kpn565v4t9pfm	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGOUT	172.23.0.1	Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1	\N	2026-12-09 13:28:01.463
cmxg5yclo003opn56uh1hddvr	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1	\N	2026-12-09 13:28:06.732
cmxg5yfay003qpn56rq0f3k4r	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGOUT	172.23.0.1	Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1	\N	2026-12-09 13:28:10.234
cmxgm6zj80003o06wjp7m4yuw	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 21:02:43.556
cmxgm6zna0009o06wmgm9qkht	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 21:02:43.702
cmxgm6znu000bo06w7ju7mji7	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 21:02:43.722
cmxgm6zo4000do06wirecalw5	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 21:02:43.732
cmxgm6zos000jo06wn6fi3y3o	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 21:02:43.757
cmxgm6zot000lo06wswbufegk	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 21:02:43.758
cmxgm6zpc000po06wbrea82r1	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 21:02:43.777
cmxgm6zqx000ro06wpy8s92p7	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 21:02:43.834
cmxgm6zr7000to06w0ark96nq	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 21:02:43.843
cmxgm6zrf000vo06w4tmitvvr	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 21:02:43.852
cmxgm708m000xo06wahcleqci	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:02:44.471
cmxgm70d1000zo06w6rpnn4qu	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:02:44.63
cmxgm71dy0014o06wownydulj	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 21:02:45.959
cmxgm71h20016o06whv0jf04z	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-09 21:02:46.07
cmxgm71ll0018o06wtm0mokhw	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:02:46.233
cmxgm71pg001ao06w1kzaxbal	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:02:46.373
cmxgm71us001co06wx8b9oanl	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:02:46.564
cmxgm71ya001eo06w5esypyug	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:02:46.69
cmxgm720h001go06wyxujljok	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-09 21:02:46.769
cmxgm7211001ko06wg8tj69ba	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:02:46.79
cmxgm722v001mo06wipcr53ca	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 21:02:46.855
cmxgm72ll001ro06w87eh93ug	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 21:02:47.529
cmxgm9cpr0005o069whs7la9w	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 21:04:33.951
cmxgm9cqs0007o0695yuy3vev	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 21:04:33.989
cmxgm9cxy000do069lbi5w40b	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 21:04:34.247
cmxgm9cz9000ho0696ijqhsze	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 21:04:34.291
cmxgm9cz6000fo069ydl2g71y	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 21:04:34.29
cmxgm9czj000jo0693goict2v	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 21:04:34.303
cmxgm9d0i000no0696ogihuap	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 21:04:34.338
cmxgm9d31000ro06934g0me1r	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 21:04:34.43
cmxgm9d59000to0699ruzxdeq	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 21:04:34.509
cmxgm9d5d000vo0697w4kpeof	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-09 21:04:34.513
cmxgm9dry000xo069rpo56w4d	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:04:35.327
cmxgm9dwm000zo069mvmg8ujy	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:04:35.494
cmxgm9en10014o0694gd8g30f	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-09 21:04:36.445
cmxgm9eor0016o0699va92v1h	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-09 21:04:36.508
cmxgm9er40018o069wy0g38l2	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:04:36.592
cmxgm9etx001ao0695w22xf7q	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:04:36.694
cmxgm9f97001co069l2lgyxoe	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:04:37.243
cmxgm9gav001eo069s48w0qdh	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:04:38.598
cmxgm9gz9001go0691e6ac7ig	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-09 21:04:39.476
cmxgm9h1e001ko069qm56apmg	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-09 21:04:39.553
cmxgm9hln001mo069w8ya7ack	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-09 21:04:40.283
cmxgm9jbs001ro069plsxk6od	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-09 21:04:42.521
cmxhyqpqp0003qc6lktmr3igw	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 19:41:45.553
cmxhyqprh0009qc6lnaziqq6t	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 19:41:45.581
cmxhyqprl000bqc6li5j56e7x	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 19:41:45.586
cmxhyqpsa000hqc6ln64cc204	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 19:41:45.61
cmxhyqpsm000jqc6lu9lzj324	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 19:41:45.622
cmxhyqpu3000nqc6lgi57y0ed	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 19:41:45.676
cmxhyqpu7000pqc6l2oveurm3	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 19:41:45.679
cmxhyqpu7000rqc6l3qcmqxls	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 19:41:45.679
cmxhyqpve000tqc6laupyh43e	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 19:41:45.672
cmxhyqpwu000vqc6lue8dknco	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 19:41:45.774
cmxhyqqa2000xqc6llxmhiwq9	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 19:41:46.25
cmxhyqqca000zqc6lw8ezfkee	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 19:41:46.331
cmxhyqqt70014qc6lib0l12o0	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 19:41:46.94
cmxhyqquw0016qc6ly4j09mfy	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-10 19:41:47
cmxhyqqxm0018qc6lh8erckpe	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 19:41:47.098
cmxhyqqzi001aqc6lc3vfq55d	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 19:41:47.166
cmxhyqr1c001cqc6lc3mi3lho	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 19:41:47.233
cmxhyqr35001eqc6ljp8axxnv	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 19:41:47.297
cmxhyqr57001gqc6lypwhccgv	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-10 19:41:47.371
cmxhyqr5v001kqc6lqcpgge13	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 19:41:47.396
cmxhyqr7j001mqc6lrldg1d57	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-10 19:41:47.456
cmxhyqrje001rqc6lvor2ejss	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 19:41:47.882
cmxhzib7l002vqc6lrw6nvlnx	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:03:13.089
cmxhzibn60036qc6lyotfjrs6	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:03:13.65
cmxhzibp30038qc6lhm47nx0f	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:03:13.719
cmxhzicdb003hqc6lbgscpk5k	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:03:14.591
cmxhzicy5003xqc6lyy8xzmuh	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:03:15.341
cmxhzidnk0041qc6lbdwkk8i4	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:03:16.256
cmxhzidoh0043qc6l1ohjsz21	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:03:16.289
cmxhzidwl0047qc6lgbwmo0mu	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:03:16.581
cmxhziejj004eqc6lmu4bq61j	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:03:17.407
cmxhziezo004lqc6ljkvhsxyc	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:03:17.988
cmxhzjy0q0003qc5j389eg9mx	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:04:29.306
cmxhzjy9u000eqc5jzb292x1t	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:04:29.634
cmxhzjyaz000gqc5juoszu5py	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:04:29.675
cmxhzjytt000pqc5jaed8d1zm	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:04:30.353
cmxhzjz5g0015qc5jwfqnd5dp	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:04:30.772
cmxhzjzg20019qc5j22yepoyk	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:04:31.155
cmxhzjzgt001bqc5jkcpz16fw	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:04:31.181
cmxhzjzj3001fqc5j26ip26u6	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:04:31.263
cmxhzjzyh001mqc5j2g330p7k	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:04:31.817
cmxhzk0bz001tqc5jwqs3k0f4	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:04:32.303
cmxhzk11c002bqc5jgp9e5fh3	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:04:33.216
cmxhzk11f002dqc5jrtjj2p9t	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:04:33.219
cmxhzk11i002fqc5jmu4kl7j5	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:04:33.223
cmxhzk128002nqc5j4n3oe3il	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:04:33.248
cmxhzk12b002pqc5jymkhpbi0	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:04:33.251
cmxhzk12n002rqc5jtye80eqw	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:04:33.264
cmxhzk13g002tqc5j8hr64g3a	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:04:33.293
cmxhzk13r002vqc5j53dukchu	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:04:33.303
cmxhzk13t002xqc5janfq1u0w	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:04:33.305
cmxhzk13t002zqc5jbepi1caj	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:04:33.306
cmxhzk1dp0031qc5jyjh2a2f6	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:04:33.661
cmxhzk1ff0033qc5jq3ujhluh	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:04:33.723
cmxhzk1s60038qc5jkys4dcqo	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:04:34.183
cmxhzk1tf003aqc5jct2wbspa	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-10 20:04:34.228
cmxhzk1va003cqc5jgj4ivzua	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:04:34.294
cmxhzk1wi003eqc5j5mw531fb	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:04:34.339
cmxhzk1xt003gqc5jiyds6q29	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:04:34.385
cmxhzk1z6003iqc5jo37clbjn	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:04:34.434
cmxhzk20m003kqc5jerhrkfo9	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-10 20:04:34.486
cmxhzk20w003oqc5jxne3d6bq	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:04:34.497
cmxhzk21w003qqc5jp7wswfdy	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-10 20:04:34.532
cmxhzk2cf003vqc5jiklncvv2	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:04:34.911
cmxhzm0v30003qc56rkeftkj4	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:06:06.303
cmxhzm13b000eqc56a9zpeesm	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:06:06.599
cmxhzm14k000gqc56xwilolbf	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:06:06.644
cmxhzm1mw000pqc56e7eupdap	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:06:07.304
cmxhzm1w80015qc56bc3nzstn	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:06:07.641
cmxhzm20p0019qc56supiior5	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:06:07.802
cmxhzm22n001bqc5640f53sjx	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:06:07.871
cmxhzm24o001fqc56r34i9z7b	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:06:07.945
cmxhzm2h0001mqc56rsbo8kuq	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:06:08.389
cmxhzm2wa001tqc56mtu4cg0d	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:06:08.938
cmxhzm3ny0027qc56mabjs0lo	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:06:09.934
cmxhzm3of002dqc56bht472yz	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:06:09.951
cmxhzm3oi002fqc56t0ulz4e7	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:06:09.955
cmxhzm3pt002lqc56fl7uwjbd	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:06:10.001
cmxhzm3pu002nqc56ghkdijdj	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:06:10.002
cmxhzm3qi002rqc56td1ss5pb	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:06:10.027
cmxhzm3qz002tqc567bojohkd	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:06:10.044
cmxhzm3r7002vqc562deuhjyp	cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:06:10.052
cmxhzm3rb002xqc56kt1b6az8	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:06:10.056
cmxhzm3rl002zqc56udnobcz9	cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	LOGIN_SUCCESS	172.23.0.1	node	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:06:10.065
cmxhzm41v0031qc5623x19sbu	cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:06:10.436
cmxhzm4450033qc56c6j4ta9w	\N	nobody@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:06:10.517
cmxhzm4h70038qc562t9s2frw	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	node	\N	2026-12-10 20:06:10.987
cmxhzm4ic003aqc5665mu6347	cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	TWO_FACTOR_FAILED	172.23.0.1	node	\N	2026-12-10 20:06:11.029
cmxhzm4k4003cqc563ni5krz4	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:06:11.092
cmxhzm4lb003eqc56sk3xj062	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:06:11.135
cmxhzm4ml003gqc56vqfgyn1s	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:06:11.182
cmxhzm4ns003iqc56x50uht07	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:06:11.225
cmxhzm4p7003kqc56e9ovw0lp	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	ACCOUNT_LOCKED	172.23.0.1	node	\N	2026-12-10 20:06:11.276
cmxhzm4ph003oqc56vclbqwlz	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_FAILED	172.23.0.1	node	\N	2026-12-10 20:06:11.285
cmxhzm4qq003qqc56lgrjr3ch	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_BLOCKED_LOCKED	172.23.0.1	node	\N	2026-12-10 20:06:11.33
cmxhzm50j003vqc5603qlo8kx	cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	LOGIN_SUCCESS	172.23.0.1	node	\N	2026-12-10 20:06:11.684
cmxhznn8n0003qc565y3l0dvr	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-10 20:07:21.959
cmxhznyir0007qc56q8aqsqly	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-10 20:07:36.579
cmxhzoa1f000bqc567nssax2e	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-10 20:07:51.507
cmxhzogil000fqc56i1cdgntb	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-10 20:07:59.901
cmxhzogxh000hqc56rff830ok	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:08:00.437
cmxhzopr3000lqc56fhmuym78	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-10 20:08:11.871
cmxhzoptu000nqc56kkr1x1bt	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:08:11.971
cmxhzoz8p000rqc56299zy6md	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-10 20:08:24.17
cmxhzozni000tqc56s42sep4q	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:08:24.702
cmxhzpdk4000xqc566u7xebx1	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-10 20:08:42.724
cmxhzpocz0011qc56i9e9lhyf	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-10 20:08:56.723
cmxhzpzwy0015qc56dr3c9w2g	cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-10 20:09:11.698
cmxhzq6qd0019qc56rwfpabwn	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-10 20:09:20.534
cmxhzq6ug001bqc56hwp0kqke	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:09:20.68
cmxhzqfm0001fqc56izq899sk	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-10 20:09:32.04
cmxhzqfol001hqc56azqs6fnk	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:09:32.133
cmxhzqol2001lqc56ltgf4qge	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_PASSWORD_OK	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	\N	2026-12-10 20:09:43.67
cmxhzqoo6001nqc56mjrepivd	cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	LOGIN_SUCCESS	172.23.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.8010.12 Safari/537.36	{"twoFactor": true, "usedRecovery": false}	2026-12-10 20:09:43.782
\.


--
-- Data for Name: SocialLink; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."SocialLink" (id, platform, url, "sortOrder", "isActive") FROM stdin;
\.


--
-- Data for Name: User; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."User" (id, email, "passwordHash", kind, status, "roleId", "fullName", locale, "emailVerifiedAt", "totpSecretEnc", "totpEnabledAt", "recoveryCodes", "isDemo", "failedLogins", "lockedUntil", "passwordChangedAt", "createdAt", "updatedAt", "marketingOptIn") FROM stdin;
cmxg0z4od0023c4w4i2h2pgys	superadmin@portal.local	$argon2id$v=19$m=19456,t=2,p=1$Fs2sDVyqKvhiTBuuTQsNUg$j98rU0rc5Mu3b66YniRHU3jboaqc2N4PCJn+cOCxXog	STAFF	ACTIVE	cmxg0z4ax000sc4w4kec1idmw	Super Admin	ar	2026-12-09 11:08:45.036	\N	\N	{}	f	0	\N	\N	2026-12-09 11:08:45.037	2026-12-09 11:08:45.037	t
cmxg0z7gi0003c49gllo6xxqa	demo.admin@demo.local	$argon2id$v=19$m=19456,t=2,p=1$XTe6ENKwjIRtZsmodZ8Mxg$UutHkMICLmNDZaq9JCS2zwz+j20VRxlZGPCT/t4J2Fk	STAFF	ACTIVE	cmxg0z4bk000tc4w45nqxw9kw	Demo Admin	ar	2026-12-09 11:08:48.641	RoG2i0KIJQRAIQov.Sh-yx8_HfGhcGrugrBFINw.jQyD83FJwK2TjC4JrhuEkZaCJka55QoHIBWAbx8uado	2026-12-09 11:08:48.641	{}	t	0	\N	\N	2026-12-09 11:08:48.643	2026-12-09 11:08:48.643	t
cmxg0z7gn0005c49gp98srwvt	demo.finance@demo.local	$argon2id$v=19$m=19456,t=2,p=1$XTe6ENKwjIRtZsmodZ8Mxg$UutHkMICLmNDZaq9JCS2zwz+j20VRxlZGPCT/t4J2Fk	STAFF	ACTIVE	cmxg0z4bz000uc4w4u0vl71hi	Demo Finance Manager	ar	2026-12-09 11:08:48.645	5mZez4Mukc2olZbD.-V_U5TtqzMDggglT82QqOw.RgC8GWgu0EykNfUrCWCSfgi8AMbXtiKjQ6E3-A7wW8E	2026-12-09 11:08:48.645	{}	t	0	\N	\N	2026-12-09 11:08:48.647	2026-12-10 20:06:09.935	t
cmxg4scb3005ipl65sdfgrs61	api-test-1796820926692@example.test	$argon2id$v=19$m=19456,t=2,p=1$yb5ug50JSo/gqcy609PQSA$WCpoyhmpFrbq1z6cQ+zEEZ3lje+M6Nf3R1xOjELk2BE	CLIENT	ACTIVE	cmxg0z4d5000xc4w49fcq41jc	API Test Client	ar	\N	\N	\N	{}	f	0	\N	\N	2026-12-09 12:55:26.799	2026-12-09 12:55:26.799	t
cmxg0z9pr00b7c49gdtwhnhli	demo.client2@demo.local	$argon2id$v=19$m=19456,t=2,p=1$XTe6ENKwjIRtZsmodZ8Mxg$UutHkMICLmNDZaq9JCS2zwz+j20VRxlZGPCT/t4J2Fk	CLIENT	ACTIVE	cmxg0z4d5000xc4w49fcq41jc	Lina Saleh (Demo)	en	2026-07-27 11:08:48.661	\N	\N	{}	t	1	\N	\N	2026-07-27 11:08:48.661	2026-12-10 20:06:10.432	t
cmxg0z7ga0001c49gb05a8unn	demo.superadmin@demo.local	$argon2id$v=19$m=19456,t=2,p=1$XTe6ENKwjIRtZsmodZ8Mxg$UutHkMICLmNDZaq9JCS2zwz+j20VRxlZGPCT/t4J2Fk	STAFF	ACTIVE	cmxg0z4ax000sc4w4kec1idmw	Demo Super Admin	ar	2026-12-09 11:08:48.63	ez0ga76TkijA733v.-FlI-voJo8HNJkdS1vg0RA.I58pWxJrJLZKfuKcSrU4H5mjMiRNz3DHXM8968WQNm0	2026-12-09 11:08:48.632	{}	t	0	\N	\N	2026-12-09 11:08:48.634	2026-12-10 20:09:43.661	t
cmxg4tj4z002epl5js7skq5ok	api-test-1796820982179@example.test	$argon2id$v=19$m=19456,t=2,p=1$WMk7zClj3dzHBA6BL5PinQ$eMJguumHLneufUmcHfYaigbjxGcjorXtCbeD8GmXHD0	CLIENT	ACTIVE	cmxg0z4d5000xc4w49fcq41jc	API Test Client	ar	\N	\N	\N	{}	f	0	\N	\N	2026-12-09 12:56:22.307	2026-12-09 12:56:22.307	t
cmxg4rp17002cpl6588y18mqi	api-test-1796820896540@example.test	$argon2id$v=19$m=19456,t=2,p=1$5Bk99gYxCPmuuYZDM+1rMA$+jppnGdR5JneNl0eOCgt7BXm7+jkaXbel4njSb0q2D0	CLIENT	ACTIVE	cmxg0z4d5000xc4w49fcq41jc	API Test Client	ar	\N	\N	\N	{}	f	0	\N	\N	2026-12-09 12:54:56.635	2026-12-09 12:54:56.635	t
cmxg4xzni002epl5j3lgsuqpo	api-test-1796821190188@example.test	$argon2id$v=19$m=19456,t=2,p=1$FAFYc9t/RbHfIxp1Q8Nn3g$lJjMBA5vDWsevFoR8LHYmhnYwkS28PAAOAqDeqjlQRo	CLIENT	ACTIVE	cmxg0z4d5000xc4w49fcq41jc	API Test Client	ar	\N	\N	\N	{}	f	0	\N	\N	2026-12-09 12:59:50.334	2026-12-09 12:59:50.334	t
cmxg4v6yk002epl5jtihlvgxf	api-test-1796821059728@example.test	$argon2id$v=19$m=19456,t=2,p=1$t6Gq1BEg+Th7hmjAZmUiRA$TEpowwhFSs0eBo46Jq6DTZzyJPPQESmgzO577+Qpyew	CLIENT	ACTIVE	cmxg0z4d5000xc4w49fcq41jc	API Test Client	ar	\N	\N	\N	{}	f	0	\N	\N	2026-12-09 12:57:39.836	2026-12-09 12:57:39.836	t
cmxg0z7h3000bc49gc5bu0t6r	demo.client1@demo.local	$argon2id$v=19$m=19456,t=2,p=1$XTe6ENKwjIRtZsmodZ8Mxg$UutHkMICLmNDZaq9JCS2zwz+j20VRxlZGPCT/t4J2Fk	CLIENT	ACTIVE	cmxg0z4d5000xc4w49fcq41jc	Omar Haddad (Demo)	ar	2026-08-11 11:08:48.661	\N	\N	{}	t	0	\N	\N	2026-08-11 11:08:48.661	2026-12-10 20:09:11.689	t
cmxg0z7gx0009c49g0r9nsqwp	demo.content@demo.local	$argon2id$v=19$m=19456,t=2,p=1$XTe6ENKwjIRtZsmodZ8Mxg$UutHkMICLmNDZaq9JCS2zwz+j20VRxlZGPCT/t4J2Fk	STAFF	ACTIVE	cmxg0z4cr000wc4w4n5h475j8	Demo Content Manager	ar	2026-12-09 11:08:48.655	Lg5QZ_CGHf3syCTs.Ek0dwatqpLBbq_CjyG5U7Q.gPgjZCBp0OEdNqEdV1ifwKowA2QKahr4CbksXSIATPg	2026-12-09 11:08:48.656	{}	t	0	\N	\N	2026-12-09 11:08:48.658	2026-12-10 20:06:09.978	t
cmxg0z7gr0007c49g36f3g6ir	demo.support@demo.local	$argon2id$v=19$m=19456,t=2,p=1$XTe6ENKwjIRtZsmodZ8Mxg$UutHkMICLmNDZaq9JCS2zwz+j20VRxlZGPCT/t4J2Fk	STAFF	ACTIVE	cmxg0z4cd000vc4w4mez6k8ib	Demo Support Agent	ar	2026-12-09 11:08:48.65	2VcrUYQc_WToplu-.xu-x_PmxHT9GN-svVmGTbg.0gNeajOxgCz6zHzUzaBMyCFhPWdtfjzRyTdHbEsZxGg	2026-12-09 11:08:48.65	{}	t	0	\N	\N	2026-12-09 11:08:48.652	2026-12-10 20:06:10.977	t
cmxg0zc5100nzc49gzg0l5c08	demo.client3@demo.local	$argon2id$v=19$m=19456,t=2,p=1$XTe6ENKwjIRtZsmodZ8Mxg$UutHkMICLmNDZaq9JCS2zwz+j20VRxlZGPCT/t4J2Fk	CLIENT	ACTIVE	cmxg0z4d5000xc4w49fcq41jc	Karim Nasser (Demo)	ar	2026-07-12 11:08:48.661	\N	\N	{}	t	0	\N	\N	2026-07-12 11:08:48.661	2026-12-10 20:06:11.675	t
cmxg5d6ca002epn66wojh5jmv	api-test-real@example.test	$argon2id$v=19$m=19456,t=2,p=1$pXgD1rOfP9U9C3r7KWW7zg$sMoXJrsLq6ia4RxTVIrSrFYsndCZ5kmT4WAGyU0wHhk	CLIENT	ACTIVE	cmxg0z4d5000xc4w49fcq41jc	API Test Client	ar	\N	\N	\N	{}	f	0	\N	\N	2026-12-09 13:11:38.842	2026-12-09 13:11:38.842	t
cmxg4wlvl002epl5jgi6214ou	api-test-1796821125632@example.test	$argon2id$v=19$m=19456,t=2,p=1$a67hhLAcbmwKSjm27EEnow$pZ/kf55Ek52gONkZPI5oWZoNitW6AvL6nkzb3XBoqdE	CLIENT	ACTIVE	cmxg0z4d5000xc4w49fcq41jc	API Test Client	ar	\N	\N	\N	{}	f	0	\N	\N	2026-12-09 12:58:45.825	2026-12-09 12:58:45.825	t
cmxg4ugaf0014pl5wiiqxrxsz	api-test-1796821025136@example.test	$argon2id$v=19$m=19456,t=2,p=1$QTqmzK/SQ0tjQ7Z1+9teJw$afyl/QQaqH4yZqx84pmVQyOmHsE99i/JcEs8pBkg1N8	CLIENT	ACTIVE	cmxg0z4d5000xc4w49fcq41jc	API Test Client	ar	\N	\N	\N	{}	f	0	\N	\N	2026-12-09 12:57:05.271	2026-12-09 12:57:05.271	t
cmxg4xdpz002epl5wory6j0p5	api-test-1796821161805@example.test	$argon2id$v=19$m=19456,t=2,p=1$FORPCX3YaZu1geBDT842ig$1IUtT2DoyT9glwGMkgpXHJcPckrlVaq06tS03j2UevU	CLIENT	ACTIVE	cmxg0z4d5000xc4w49fcq41jc	API Test Client	ar	\N	\N	\N	{}	f	0	\N	\N	2026-12-09 12:59:21.911	2026-12-09 12:59:21.911	t
cmxg4vudl002epl5jsg75sct9	api-test-1796821090089@example.test	$argon2id$v=19$m=19456,t=2,p=1$ohVux7VpPXZIsNkuCvbx4w$SeJQGLtJMVCvjCKlMgtEgIF6Pi6AFZed79q4hJd8n4g	CLIENT	ACTIVE	cmxg0z4d5000xc4w49fcq41jc	API Test Client	ar	\N	\N	\N	{}	f	0	\N	\N	2026-12-09 12:58:10.186	2026-12-09 12:58:10.186	t
\.


--
-- Data for Name: WebsiteSection; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."WebsiteSection" (id, key, type, "sortOrder", enabled, content, draft, "publishedAt", "updatedAt") FROM stdin;
cmxg0z4f8000zc4w4931pvinw	promotions	promotions	20	t	{"ar": {"image": "/assets/sections/promo.svg", "title": "العروض والمكافآت", "eyebrow": "العروض", "subtitle": "تُعرض هنا العروض المعتمدة والسارية فقط، مع شروطها وأحكامها كاملة."}, "en": {"image": "/assets/sections/promo.svg", "title": "Promotions and rewards", "eyebrow": "Offers", "subtitle": "Only approved, currently valid offers are shown here, with their full terms and conditions."}}	\N	2026-12-09 11:08:44.707	2026-12-09 11:08:44.709
cmxg0z4fj0010c4w48cyf78sz	why	why	30	t	{"ar": {"cards": [{"body": "رسوم الحسابات وفروق الأسعار والعمولات معروضة بشفافية حسب الخدمات المتاحة فعليًا.", "href": "#funding", "icon": "/assets/icons/costs.svg", "title": "تكاليف التداول", "linkLabel": "اطّلع على التفاصيل"}, {"body": "معلومات عن منصات TradingView وMetaTrader 4 وMetaTrader 5 وأدوات التحليل والرسوم البيانية، مع توضيح المتاح منها.", "href": "#platforms", "icon": "/assets/icons/tech.svg", "title": "تكنولوجيا متطورة", "linkLabel": "المنصات"}, {"body": "فريق دعم وخبراء ولغات متعددة ومصادر تعليمية لمساعدتك في كل خطوة.", "href": "#support", "icon": "/assets/icons/support.svg", "title": "الدعم وخدمة العملاء", "linkLabel": "تواصل معنا"}], "title": "لماذا تختار منصتنا؟", "eyebrow": "لماذا نحن", "subtitle": "ثلاثة أسباب تجعل تجربتك أوضح وأكثر ثقة."}, "en": {"cards": [{"body": "Account fees, spreads and commissions shown transparently for the services actually offered.", "href": "#funding", "icon": "/assets/icons/costs.svg", "title": "Trading costs", "linkLabel": "See the details"}, {"body": "Information on TradingView, MetaTrader 4 and MetaTrader 5, analysis tools and charting, with what is available made clear.", "href": "#platforms", "icon": "/assets/icons/tech.svg", "title": "Advanced technology", "linkLabel": "Platforms"}, {"body": "Support staff, experts, several languages and learning resources to help you at every step.", "href": "#support", "icon": "/assets/icons/support.svg", "title": "Support and service", "linkLabel": "Contact us"}], "title": "Why choose our platform?", "eyebrow": "Why us", "subtitle": "Three reasons for a clearer, more confident experience."}}	\N	2026-12-09 11:08:44.717	2026-12-09 11:08:44.719
cmxg0z4fu0011c4w4mptrqonp	news	news	40	t	{"ar": {"title": "أخبار الأسواق والفرص المالية", "eyebrow": "الأخبار والفرص", "subtitle": "الأسواق والشركات العالمية والمنتجات الجديدة والتكنولوجيا والذكاء الاصطناعي.", "moreLabel": "اعرف المزيد"}, "en": {"title": "Market news and opportunities", "eyebrow": "News and opportunities", "subtitle": "Markets, global companies, new products, technology and artificial intelligence.", "moreLabel": "Learn more"}}	\N	2026-12-09 11:08:44.729	2026-12-09 11:08:44.73
cmxg0z4g50012c4w49r0m2l2p	products	products	50	t	{"ar": {"image": "/assets/sections/products.svg", "title": "منتجات التداول عبر الإنترنت", "eyebrow": "المنتجات", "subtitle": "مئات الأدوات في فئات متعددة. اختر الفئة لعرض تفاصيلها.", "detailsLabel": "عرض التفاصيل"}, "en": {"image": "/assets/sections/products.svg", "title": "Online trading products", "eyebrow": "Products", "subtitle": "Many instruments across several asset classes. Pick a class to see its details.", "detailsLabel": "View details"}}	\N	2026-12-09 11:08:44.74	2026-12-09 11:08:44.741
cmxg0z4gg0013c4w4df2xfbch	steps	steps	60	t	{"ar": {"cta": {"href": "/register", "label": "فتح حساب"}, "steps": [{"body": "أنشئ حسابك وأدخل بياناتك وأكّد بريدك الإلكتروني، ثم يراجع فريقنا الحساب ويفعّله.", "icon": "", "image": "/assets/steps/step-1.svg", "title": "الخطوة 1: إعداد الحساب"}, {"body": "قدّم طلب إيداع عبر وسائل الدفع المتاحة فعليًا وتابع حالته حتى التنفيذ.", "icon": "", "image": "/assets/steps/step-2.svg", "title": "الخطوة 2: التمويل"}, {"body": "انتقل إلى منصات التداول الخارجية المعتمدة المرتبطة بخدماتنا عند توفرها.", "icon": "", "image": "/assets/steps/step-3.svg", "title": "الخطوة 3: بدء التداول"}], "title": "افتح حسابك في ثلاث خطوات", "eyebrow": "الحسابات", "subtitle": "عملية واضحة من التسجيل حتى الوصول إلى الخدمات."}, "en": {"cta": {"href": "/register", "label": "Open account"}, "steps": [{"body": "Create your account, enter your details and confirm your e-mail; our team then reviews and activates it.", "icon": "", "image": "/assets/steps/step-1.svg", "title": "Step 1: Set up your account"}, {"body": "Submit a deposit request through the payment methods actually available and follow it until it is executed.", "icon": "", "image": "/assets/steps/step-2.svg", "title": "Step 2: Fund it"}, {"body": "Go to the approved external trading platforms linked to our services, where available.", "icon": "", "image": "/assets/steps/step-3.svg", "title": "Step 3: Start trading"}], "title": "Open your account in three steps", "eyebrow": "Accounts", "subtitle": "A clear path from sign-up to accessing the services."}}	\N	2026-12-09 11:08:44.751	2026-12-09 11:08:44.752
cmxg0z4es000yc4w47pn3w782	hero	hero	10	t	{"ar": {"image": "/assets/hero/hero-markets.svg", "title": "الأسواق العالمية بين يديك، بوضوح كامل", "badges": ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"], "eyebrow": "بوابة عملاء احترافية", "ctaLogin": "تسجيل الدخول", "imageAlt": "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب", "subtitle": "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.", "ctaPrimary": {"href": "#accounts", "label": "ابدأ التداول"}, "ctaSecondary": {"href": "/register", "label": "فتح حساب"}}, "en": {"image": "/assets/hero/hero-markets.svg", "title": "Global markets in your hands, with full clarity", "badges": ["Live account overview", "Complete transaction history", "Two-factor protection"], "eyebrow": "A professional client portal", "ctaLogin": "Sign in", "imageAlt": "Phone showing a currency chart with coins and gold bars", "subtitle": "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.", "ctaPrimary": {"href": "#accounts", "label": "Start trading"}, "ctaSecondary": {"href": "/register", "label": "Open account"}}}	\N	2026-12-09 11:08:44.691	2026-12-10 20:06:16.162
cmxg0z4gs0014c4w4n255nim5	funding	funding	70	t	{"ar": {"body": "تُقدَّم طلبات الإيداع والسحب من لوحة العميل، ويراجعها الفريق المالي قبل تنفيذها. لا يتغير الرصيد إلا بعد تنفيذ العملية فعليًا.", "note": "ظهور شعار وسيلة دفع لا يعني وجود تكامل مباشر معها؛ الوسائل المفعّلة فقط هي المتاحة للطلبات.", "image": "/assets/sections/funding.svg", "title": "إدارة الأموال بسهولة", "eyebrow": "التمويل", "subtitle": "وسائل الإيداع والسحب المتاحة، وأوقات المعالجة لكل وسيلة."}, "en": {"body": "Deposit and withdrawal requests are submitted from the client dashboard and reviewed by the finance team before execution. The balance only changes once the transaction is actually executed.", "note": "A payment method's logo does not mean a direct integration exists; only enabled methods accept requests.", "image": "/assets/sections/funding.svg", "title": "Manage your money with ease", "eyebrow": "Funding", "subtitle": "Available deposit and withdrawal methods, with processing times for each."}}	\N	2026-12-09 11:08:44.763	2026-12-09 11:08:44.764
cmxg0z4h30015c4w40cte0ibl	platforms	platforms	80	t	{"ar": {"image": "/assets/sections/platforms.svg", "title": "منصات التداول", "eyebrow": "المنصات", "subtitle": "اختر المنصة التي تناسب أسلوبك. نوضح لكل منصة ما إذا كانت مرتبطة بخدماتنا فعليًا.", "openLabel": "زيارة المنصة"}, "en": {"image": "/assets/sections/platforms.svg", "title": "Trading platforms", "eyebrow": "Platforms", "subtitle": "Choose the platform that fits your style. Each one states whether it is actually connected to our services.", "openLabel": "Visit platform"}}	\N	2026-12-09 11:08:44.774	2026-12-09 11:08:44.776
cmxg0z4hf0016c4w47dvtswla	education	education	90	t	{"ar": {"image": "/assets/sections/education.svg", "title": "تعلّم التداول", "topics": ["تعلم التداول", "تحليل الأسواق المالية", "تحليل الرسوم البيانية", "إدارة المخاطر", "المصطلحات المالية"], "eyebrow": "الدليل", "subtitle": "مقالات وفيديوهات تعليمية من الأساسيات حتى إدارة المخاطر."}, "en": {"image": "/assets/sections/education.svg", "title": "Learn to trade", "topics": ["Learn trading", "Market analysis", "Chart analysis", "Risk management", "Financial terms"], "eyebrow": "Guide", "subtitle": "Articles and videos from the basics to risk management."}}	\N	2026-12-09 11:08:44.786	2026-12-09 11:08:44.787
cmxg0z4hs0017c4w4qmnqmnqe	security	security	100	t	{"ar": {"image": "/assets/sections/security.svg", "items": [{"body": "كلمات مرور مشفّرة بخوارزمية Argon2، وقفل مؤقت بعد المحاولات الفاشلة.", "icon": "lock", "title": "حماية الحسابات"}, {"body": "رموز تطبيق المصادقة لكل دخول، وإلزامية لفريق الإدارة.", "icon": "smartphone", "title": "التحقق بخطوتين"}, {"body": "كل عميل يرى بياناته فقط، مع فصل كامل بين الحسابات.", "icon": "user-check", "title": "حماية البيانات الشخصية"}, {"body": "أسرار المصادقة مشفّرة في قاعدة البيانات، والاتصال عبر HTTPS عند النشر.", "icon": "key-round", "title": "تشفير البيانات"}, {"body": "كل تغيير في الرصيد عملية موثقة، مع موافقة ثانية على العمليات الكبيرة وسجل تدقيق لا يمكن تعديله.", "icon": "shield-check", "title": "حماية العمليات المالية"}, {"body": "مراجعة بيانات العميل ووثائقه قبل تفعيل الحساب.", "icon": "badge-check", "title": "التحقق من الهوية"}], "title": "حماية حسابك وبياناتك", "eyebrow": "الأمان", "subtitle": "إجراءات حماية مطبّقة فعليًا في هذا النظام."}, "en": {"image": "/assets/sections/security.svg", "items": [{"body": "Passwords hashed with Argon2, and a temporary lock after failed attempts.", "icon": "lock", "title": "Account protection"}, {"body": "Authenticator-app codes at sign-in, mandatory for staff.", "icon": "smartphone", "title": "Two-factor authentication"}, {"body": "Each client sees only their own data, with full separation between accounts.", "icon": "user-check", "title": "Personal data protection"}, {"body": "Authentication secrets are encrypted in the database; traffic uses HTTPS when deployed.", "icon": "key-round", "title": "Data encryption"}, {"body": "Every balance change is a documented transaction, large ones need a second approval, and the audit log cannot be edited.", "icon": "shield-check", "title": "Financial operations protection"}, {"body": "Client details and documents are reviewed before an account is activated.", "icon": "badge-check", "title": "Identity verification"}], "title": "Protecting your account and data", "eyebrow": "Security", "subtitle": "Protections that are actually implemented in this system."}}	\N	2026-12-09 11:08:44.798	2026-12-09 11:08:44.8
cmxg0z4i70018c4w4ide7hcxe	about	about	110	t	{"ar": {"body": "أضف هنا نبذة عن الشركة المشغّلة للموقع من لوحة الإدارة.", "team": [], "image": "/assets/sections/about.svg", "title": "نبذة عن الشركة", "vision": "أضف رؤية الشركة من لوحة الإدارة.", "eyebrow": "من نحن", "mission": "أضف رسالة الشركة من لوحة الإدارة.", "services": ["بوابة عملاء لمتابعة الحسابات", "كشوف حساب PDF وExcel", "دعم بالعربية والإنجليزية"]}, "en": {"body": "Add an introduction to the company operating this website from the admin panel.", "team": [], "image": "/assets/sections/about.svg", "title": "About the company", "vision": "Add the company's vision from the admin panel.", "eyebrow": "About us", "mission": "Add the company's mission from the admin panel.", "services": ["Client portal for following accounts", "PDF and Excel statements", "Support in Arabic and English"]}}	\N	2026-12-09 11:08:44.813	2026-12-09 11:08:44.815
cmxg0z4il0019c4w4j2oz86zk	partners	partners	120	t	{"ar": {"image": "/assets/sections/partners.svg", "items": [{"body": "عرّف الآخرين بخدماتنا وفق شروط البرنامج المعتمدة.", "icon": "users", "title": "برنامج الإحالة"}, {"body": "تعاون مع شركات ومؤسسات تقدم خدمات مكملة.", "icon": "handshake", "title": "الشراكات التجارية"}, {"body": "نموذج شراكة للمحترفين الذين يقدمون عملاء جددًا.", "icon": "briefcase", "title": "الوسطاء المعرّفون"}], "title": "كن شريكًا لنا", "eyebrow": "الشركاء", "subtitle": "برامج الإحالة والشراكات التجارية. أرسل طلبك وسيتواصل معك فريقنا.", "formTitle": "طلب شراكة"}, "en": {"image": "/assets/sections/partners.svg", "items": [{"body": "Introduce others to our services under the approved programme terms.", "icon": "users", "title": "Referral programme"}, {"body": "Work with companies and institutions offering complementary services.", "icon": "handshake", "title": "Business partnerships"}, {"body": "A partnership model for professionals who introduce new clients.", "icon": "briefcase", "title": "Introducing brokers"}], "title": "Become a partner", "eyebrow": "Partners", "subtitle": "Referral and business partnership programmes. Send your request and our team will contact you.", "formTitle": "Partnership request"}}	\N	2026-12-09 11:08:44.827	2026-12-09 11:08:44.829
cmxg0z4iz001ac4w4i28c62ma	support	support	130	t	{"ar": {"image": "/assets/sections/support.svg", "title": "نحن هنا لمساعدتك", "eyebrow": "الدعم", "faqTitle": "الأسئلة الشائعة", "subtitle": "تواصل معنا عبر القناة التي تناسبك، أو تصفح الأسئلة الشائعة.", "formTitle": "أرسل رسالة"}, "en": {"image": "/assets/sections/support.svg", "title": "We are here to help", "eyebrow": "Support", "faqTitle": "Frequently asked questions", "subtitle": "Reach us through the channel that suits you, or browse the frequently asked questions.", "formTitle": "Send a message"}}	\N	2026-12-09 11:08:44.842	2026-12-09 11:08:44.844
\.


--
-- Data for Name: WebsiteSetting; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."WebsiteSetting" (key, value, draft, "updatedAt") FROM stdin;
brand	{"logoUrl": "", "taglineAr": "إدارة حسابك المالي بوضوح وأمان", "taglineEn": "Your financial account, clearly and securely", "faviconUrl": "", "siteNameAr": "منصة العملاء المالية", "siteNameEn": "Financial Client Portal"}	\N	2026-12-09 11:08:44.641
theme	{"loss": "#dc3545", "navy": "#1f1f1f", "text": "#101828", "muted": "#475467", "accent": "#c98a55", "profit": "#198754", "radius": "12", "primary": "#59ded2", "surface": "#f4f7f7", "navyDeep": "#141414", "accentInk": "#2a1406", "fontLatin": "Manrope", "fontArabic": "IBM Plex Sans Arabic", "primaryInk": "#062523", "primaryDeep": "#006b67"}	\N	2026-12-09 11:08:44.658
contact	{"email": "", "phone": "", "hoursAr": "", "hoursEn": "", "whatsapp": "", "addressAr": "", "addressEn": "", "countries": [], "copyrightAr": "جميع الحقوق محفوظة", "copyrightEn": "All rights reserved", "legalInfoAr": "", "legalInfoEn": "", "companyNameAr": "", "companyNameEn": "", "riskWarningAr": "تحذير من المخاطر: تداول عقود الفروقات والعملات والمنتجات ذات الرافعة المالية ينطوي على درجة عالية من المخاطر وقد لا يناسب جميع المستثمرين. قد تخسر جزءًا من رأس مالك أو كله. الأداء السابق لا يضمن النتائج المستقبلية. تأكد من فهمك الكامل للمخاطر واطلب استشارة مستقلة عند الحاجة.", "riskWarningEn": "Risk warning: Trading CFDs, forex and other leveraged products carries a high level of risk and may not be suitable for all investors. You may lose some or all of your capital. Past performance is not a guarantee of future results. Make sure you fully understand the risks and seek independent advice if necessary."}	\N	2026-12-09 11:08:44.666
seo	{"descAr": "موقع تعريفي وبوابة عملاء لمتابعة الحسابات والعمليات المالية.", "descEn": "Information website and client portal for following accounts and financial transactions.", "titleAr": "منصة العملاء المالية", "titleEn": "Financial Client Portal", "ogImageUrl": ""}	\N	2026-12-09 11:08:44.675
system	{"timezone": "Asia/Qatar", "currencies": ["USD", "EUR", "GBP", "AED", "QAR", "SAR", "JOD"], "accountPrefix": "FCP", "defaultCurrency": "USD", "publicRegistration": true, "dualApprovalThreshold": "5000"}	\N	2026-12-09 11:08:44.683
otp	{"length": 6, "ttlMinutes": 5, "maxAttempts": 5, "resendSeconds": 60, "emailSubjectAr": "رمز التحقق لعمليتك المالية", "emailSubjectEn": "Your verification code"}	\N	2026-12-10 19:40:55.184
requests	{"depositReviewMaxHours": 24, "depositReviewMinHours": 1, "withdrawalReviewMaxHours": 72, "withdrawalReviewMinHours": 24}	\N	2026-12-10 19:40:55.195
\.


--
-- Data for Name: WithdrawalRequest; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."WithdrawalRequest" (id, reference, "accountId", "userId", amount, currency, "paymentMethodId", "destinationDetails", "clientNote", status, "infoRequest", "rejectionReason", "completedTxId", "createdAt", "updatedAt") FROM stdin;
cmxg0z9p000b3c49ghm93p8jb	WR-DEMO-01	cmxg0z7hk000ec49gw00ker8c	cmxg0z7h3000bc49gc5bu0t6r	750.0000	USD	cmxg0z4kh001oc4w48iaufohi	Bank account ending 4411 (Demo)	\N	UNDER_REVIEW	\N	\N	\N	2026-12-09 11:08:51.54	2026-12-09 11:08:51.54
cmxg0zc4n00nvc49gwwefcqdn	WR-DEMO-11	cmxg0z9q400bac49g7i1g0rbu	cmxg0z9pr00b7c49gdtwhnhli	750.0000	EUR	cmxg0z4kh001oc4w48iaufohi	Bank account ending 4411 (Demo)	\N	UNDER_REVIEW	\N	\N	\N	2026-12-09 11:08:54.695	2026-12-09 11:08:54.695
cmxg0zemj012dc49ge7ek99qn	WR-DEMO-21	cmxg0zc5c00o2c49gsahjcc90	cmxg0zc5100nzc49gzg0l5c08	750.0000	USD	cmxg0z4kh001oc4w48iaufohi	Bank account ending 4411 (Demo)	\N	UNDER_REVIEW	\N	\N	\N	2026-12-09 11:08:57.931	2026-12-09 11:08:57.931
\.


--
-- Data for Name: _prisma_migrations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public._prisma_migrations (id, checksum, finished_at, migration_name, logs, rolled_back_at, started_at, applied_steps_count) FROM stdin;
d7c30285-042f-441e-a997-c4775d508b0c	915203eba7ff49e1f4eac6f915d6d7e2daf0988f3794106b81582abb82e58330	2026-12-09 11:04:54.878375+00	20261209110453_init	\N	\N	2026-12-09 11:04:54.0121+00	1
e5d432e7-8f76-45cc-8691-77950e720f2a	8ca0c0d0ac9b05f22ba3aff73eeffc128322c9f5bc4f0079ce8b509b73c5c85d	2026-12-09 11:05:24.955596+00	20261209111000_integrity_guards	\N	\N	2026-12-09 11:05:24.926103+00	1
80a08bd5-436a-4652-8df9-b8d4309d9356	056f2a493a79a08be69a50261029ab33cc11522cdb6c436fcf6176ec8b64f690	2026-12-09 21:12:14.565011+00	20261210090000_financial_controls_otp	\N	\N	2026-12-09 21:12:14.24636+00	1
\.


--
-- Name: FinancialTransaction_seq_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public."FinancialTransaction_seq_seq"', 330, true);


--
-- Name: AccountBalanceHistory AccountBalanceHistory_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AccountBalanceHistory"
    ADD CONSTRAINT "AccountBalanceHistory_pkey" PRIMARY KEY (id);


--
-- Name: Article Article_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Article"
    ADD CONSTRAINT "Article_pkey" PRIMARY KEY (id);


--
-- Name: AuditLog AuditLog_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AuditLog"
    ADD CONSTRAINT "AuditLog_pkey" PRIMARY KEY (id);


--
-- Name: AuthToken AuthToken_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AuthToken"
    ADD CONSTRAINT "AuthToken_pkey" PRIMARY KEY (id);


--
-- Name: ClientAccount ClientAccount_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."ClientAccount"
    ADD CONSTRAINT "ClientAccount_pkey" PRIMARY KEY (id);


--
-- Name: ClientProfile ClientProfile_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."ClientProfile"
    ADD CONSTRAINT "ClientProfile_pkey" PRIMARY KEY (id);


--
-- Name: ContactSubmission ContactSubmission_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."ContactSubmission"
    ADD CONSTRAINT "ContactSubmission_pkey" PRIMARY KEY (id);


--
-- Name: DepositRequest DepositRequest_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."DepositRequest"
    ADD CONSTRAINT "DepositRequest_pkey" PRIMARY KEY (id);


--
-- Name: Faq Faq_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Faq"
    ADD CONSTRAINT "Faq_pkey" PRIMARY KEY (id);


--
-- Name: FinancialAdjustment FinancialAdjustment_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."FinancialAdjustment"
    ADD CONSTRAINT "FinancialAdjustment_pkey" PRIMARY KEY (id);


--
-- Name: FinancialDocument FinancialDocument_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."FinancialDocument"
    ADD CONSTRAINT "FinancialDocument_pkey" PRIMARY KEY (id);


--
-- Name: FinancialTransaction FinancialTransaction_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."FinancialTransaction"
    ADD CONSTRAINT "FinancialTransaction_pkey" PRIMARY KEY (id);


--
-- Name: LegalDocument LegalDocument_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."LegalDocument"
    ADD CONSTRAINT "LegalDocument_pkey" PRIMARY KEY (id);


--
-- Name: LoginSession LoginSession_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."LoginSession"
    ADD CONSTRAINT "LoginSession_pkey" PRIMARY KEY (id);


--
-- Name: MediaAsset MediaAsset_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."MediaAsset"
    ADD CONSTRAINT "MediaAsset_pkey" PRIMARY KEY (id);


--
-- Name: Notification Notification_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Notification"
    ADD CONSTRAINT "Notification_pkey" PRIMARY KEY (id);


--
-- Name: OtpChallenge OtpChallenge_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."OtpChallenge"
    ADD CONSTRAINT "OtpChallenge_pkey" PRIMARY KEY (id);


--
-- Name: PaymentMethod PaymentMethod_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."PaymentMethod"
    ADD CONSTRAINT "PaymentMethod_pkey" PRIMARY KEY (id);


--
-- Name: Permission Permission_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Permission"
    ADD CONSTRAINT "Permission_pkey" PRIMARY KEY (id);


--
-- Name: Platform Platform_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Platform"
    ADD CONSTRAINT "Platform_pkey" PRIMARY KEY (id);


--
-- Name: Product Product_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Product"
    ADD CONSTRAINT "Product_pkey" PRIMARY KEY (id);


--
-- Name: Promotion Promotion_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Promotion"
    ADD CONSTRAINT "Promotion_pkey" PRIMARY KEY (id);


--
-- Name: RequestEvent RequestEvent_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RequestEvent"
    ADD CONSTRAINT "RequestEvent_pkey" PRIMARY KEY (id);


--
-- Name: RolePermission RolePermission_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RolePermission"
    ADD CONSTRAINT "RolePermission_pkey" PRIMARY KEY ("roleId", "permissionId");


--
-- Name: Role Role_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Role"
    ADD CONSTRAINT "Role_pkey" PRIMARY KEY (id);


--
-- Name: SecurityEvent SecurityEvent_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SecurityEvent"
    ADD CONSTRAINT "SecurityEvent_pkey" PRIMARY KEY (id);


--
-- Name: SocialLink SocialLink_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SocialLink"
    ADD CONSTRAINT "SocialLink_pkey" PRIMARY KEY (id);


--
-- Name: User User_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."User"
    ADD CONSTRAINT "User_pkey" PRIMARY KEY (id);


--
-- Name: WebsiteSection WebsiteSection_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."WebsiteSection"
    ADD CONSTRAINT "WebsiteSection_pkey" PRIMARY KEY (id);


--
-- Name: WebsiteSetting WebsiteSetting_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."WebsiteSetting"
    ADD CONSTRAINT "WebsiteSetting_pkey" PRIMARY KEY (key);


--
-- Name: WithdrawalRequest WithdrawalRequest_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."WithdrawalRequest"
    ADD CONSTRAINT "WithdrawalRequest_pkey" PRIMARY KEY (id);


--
-- Name: _prisma_migrations _prisma_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public._prisma_migrations
    ADD CONSTRAINT _prisma_migrations_pkey PRIMARY KEY (id);


--
-- Name: AccountBalanceHistory_accountId_day_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "AccountBalanceHistory_accountId_day_key" ON public."AccountBalanceHistory" USING btree ("accountId", day);


--
-- Name: Article_slug_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "Article_slug_key" ON public."Article" USING btree (slug);


--
-- Name: AuditLog_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "AuditLog_createdAt_idx" ON public."AuditLog" USING btree ("createdAt");


--
-- Name: AuditLog_entityType_entityId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "AuditLog_entityType_entityId_idx" ON public."AuditLog" USING btree ("entityType", "entityId");


--
-- Name: AuthToken_tokenHash_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "AuthToken_tokenHash_key" ON public."AuthToken" USING btree ("tokenHash");


--
-- Name: ClientAccount_accountNumber_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "ClientAccount_accountNumber_key" ON public."ClientAccount" USING btree ("accountNumber");


--
-- Name: ClientAccount_userId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "ClientAccount_userId_idx" ON public."ClientAccount" USING btree ("userId");


--
-- Name: ClientProfile_userId_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "ClientProfile_userId_key" ON public."ClientProfile" USING btree ("userId");


--
-- Name: ContactSubmission_status_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "ContactSubmission_status_createdAt_idx" ON public."ContactSubmission" USING btree (status, "createdAt");


--
-- Name: DepositRequest_completedTxId_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "DepositRequest_completedTxId_key" ON public."DepositRequest" USING btree ("completedTxId");


--
-- Name: DepositRequest_reference_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "DepositRequest_reference_key" ON public."DepositRequest" USING btree (reference);


--
-- Name: DepositRequest_status_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "DepositRequest_status_createdAt_idx" ON public."DepositRequest" USING btree (status, "createdAt");


--
-- Name: DepositRequest_userId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "DepositRequest_userId_idx" ON public."DepositRequest" USING btree ("userId");


--
-- Name: FinancialAdjustment_correctionTxId_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "FinancialAdjustment_correctionTxId_key" ON public."FinancialAdjustment" USING btree ("correctionTxId");


--
-- Name: FinancialAdjustment_originalTxId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "FinancialAdjustment_originalTxId_idx" ON public."FinancialAdjustment" USING btree ("originalTxId");


--
-- Name: FinancialDocument_storageKey_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "FinancialDocument_storageKey_key" ON public."FinancialDocument" USING btree ("storageKey");


--
-- Name: FinancialTransaction_accountId_status_occurredAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "FinancialTransaction_accountId_status_occurredAt_idx" ON public."FinancialTransaction" USING btree ("accountId", status, "occurredAt");


--
-- Name: FinancialTransaction_accountId_type_externalReference_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "FinancialTransaction_accountId_type_externalReference_key" ON public."FinancialTransaction" USING btree ("accountId", type, "externalReference");


--
-- Name: FinancialTransaction_idempotencyKey_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "FinancialTransaction_idempotencyKey_key" ON public."FinancialTransaction" USING btree ("idempotencyKey");


--
-- Name: FinancialTransaction_reference_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "FinancialTransaction_reference_key" ON public."FinancialTransaction" USING btree (reference);


--
-- Name: FinancialTransaction_seq_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "FinancialTransaction_seq_key" ON public."FinancialTransaction" USING btree (seq);


--
-- Name: FinancialTransaction_status_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "FinancialTransaction_status_createdAt_idx" ON public."FinancialTransaction" USING btree (status, "createdAt");


--
-- Name: LegalDocument_slug_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "LegalDocument_slug_key" ON public."LegalDocument" USING btree (slug);


--
-- Name: LoginSession_tokenHash_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "LoginSession_tokenHash_key" ON public."LoginSession" USING btree ("tokenHash");


--
-- Name: LoginSession_userId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "LoginSession_userId_idx" ON public."LoginSession" USING btree ("userId");


--
-- Name: MediaAsset_storageKey_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "MediaAsset_storageKey_key" ON public."MediaAsset" USING btree ("storageKey");


--
-- Name: Notification_userId_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "Notification_userId_createdAt_idx" ON public."Notification" USING btree ("userId", "createdAt");


--
-- Name: OtpChallenge_depositRequestId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "OtpChallenge_depositRequestId_idx" ON public."OtpChallenge" USING btree ("depositRequestId");


--
-- Name: OtpChallenge_userId_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "OtpChallenge_userId_createdAt_idx" ON public."OtpChallenge" USING btree ("userId", "createdAt");


--
-- Name: OtpChallenge_withdrawalRequestId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "OtpChallenge_withdrawalRequestId_idx" ON public."OtpChallenge" USING btree ("withdrawalRequestId");


--
-- Name: PaymentMethod_key_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "PaymentMethod_key_key" ON public."PaymentMethod" USING btree (key);


--
-- Name: Permission_key_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "Permission_key_key" ON public."Permission" USING btree (key);


--
-- Name: Platform_slug_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "Platform_slug_key" ON public."Platform" USING btree (slug);


--
-- Name: Product_slug_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "Product_slug_key" ON public."Product" USING btree (slug);


--
-- Name: Role_key_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "Role_key_key" ON public."Role" USING btree (key);


--
-- Name: SecurityEvent_type_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "SecurityEvent_type_createdAt_idx" ON public."SecurityEvent" USING btree (type, "createdAt");


--
-- Name: SecurityEvent_userId_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "SecurityEvent_userId_createdAt_idx" ON public."SecurityEvent" USING btree ("userId", "createdAt");


--
-- Name: User_email_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "User_email_key" ON public."User" USING btree (email);


--
-- Name: User_kind_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "User_kind_status_idx" ON public."User" USING btree (kind, status);


--
-- Name: WebsiteSection_key_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "WebsiteSection_key_key" ON public."WebsiteSection" USING btree (key);


--
-- Name: WithdrawalRequest_completedTxId_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "WithdrawalRequest_completedTxId_key" ON public."WithdrawalRequest" USING btree ("completedTxId");


--
-- Name: WithdrawalRequest_reference_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "WithdrawalRequest_reference_key" ON public."WithdrawalRequest" USING btree (reference);


--
-- Name: WithdrawalRequest_status_createdAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "WithdrawalRequest_status_createdAt_idx" ON public."WithdrawalRequest" USING btree (status, "createdAt");


--
-- Name: WithdrawalRequest_userId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "WithdrawalRequest_userId_idx" ON public."WithdrawalRequest" USING btree ("userId");


--
-- Name: FinancialAdjustment fcp_adjustment_append_only; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER fcp_adjustment_append_only BEFORE DELETE OR UPDATE ON public."FinancialAdjustment" FOR EACH ROW EXECUTE FUNCTION public.fcp_append_only();


--
-- Name: AuditLog fcp_audit_append_only; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER fcp_audit_append_only BEFORE DELETE OR UPDATE ON public."AuditLog" FOR EACH ROW EXECUTE FUNCTION public.fcp_append_only();


--
-- Name: AuditLog fcp_audit_no_truncate; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER fcp_audit_no_truncate BEFORE TRUNCATE ON public."AuditLog" FOR EACH STATEMENT EXECUTE FUNCTION public.fcp_append_only();


--
-- Name: RequestEvent fcp_request_event_append_only; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER fcp_request_event_append_only BEFORE DELETE OR UPDATE ON public."RequestEvent" FOR EACH ROW EXECUTE FUNCTION public.fcp_append_only();


--
-- Name: FinancialTransaction fcp_tx_guard_del; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER fcp_tx_guard_del BEFORE DELETE ON public."FinancialTransaction" FOR EACH ROW EXECUTE FUNCTION public.fcp_tx_guard();


--
-- Name: FinancialTransaction fcp_tx_guard_upd; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER fcp_tx_guard_upd BEFORE UPDATE ON public."FinancialTransaction" FOR EACH ROW EXECUTE FUNCTION public.fcp_tx_guard();


--
-- Name: FinancialTransaction fcp_tx_no_truncate; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER fcp_tx_no_truncate BEFORE TRUNCATE ON public."FinancialTransaction" FOR EACH STATEMENT EXECUTE FUNCTION public.fcp_append_only();


--
-- Name: AccountBalanceHistory AccountBalanceHistory_accountId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AccountBalanceHistory"
    ADD CONSTRAINT "AccountBalanceHistory_accountId_fkey" FOREIGN KEY ("accountId") REFERENCES public."ClientAccount"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: AuthToken AuthToken_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AuthToken"
    ADD CONSTRAINT "AuthToken_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: ClientAccount ClientAccount_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."ClientAccount"
    ADD CONSTRAINT "ClientAccount_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: ClientProfile ClientProfile_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."ClientProfile"
    ADD CONSTRAINT "ClientProfile_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: DepositRequest DepositRequest_accountId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."DepositRequest"
    ADD CONSTRAINT "DepositRequest_accountId_fkey" FOREIGN KEY ("accountId") REFERENCES public."ClientAccount"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: FinancialAdjustment FinancialAdjustment_correctionTxId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."FinancialAdjustment"
    ADD CONSTRAINT "FinancialAdjustment_correctionTxId_fkey" FOREIGN KEY ("correctionTxId") REFERENCES public."FinancialTransaction"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: FinancialAdjustment FinancialAdjustment_originalTxId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."FinancialAdjustment"
    ADD CONSTRAINT "FinancialAdjustment_originalTxId_fkey" FOREIGN KEY ("originalTxId") REFERENCES public."FinancialTransaction"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: FinancialDocument FinancialDocument_depositRequestId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."FinancialDocument"
    ADD CONSTRAINT "FinancialDocument_depositRequestId_fkey" FOREIGN KEY ("depositRequestId") REFERENCES public."DepositRequest"(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: FinancialDocument FinancialDocument_transactionId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."FinancialDocument"
    ADD CONSTRAINT "FinancialDocument_transactionId_fkey" FOREIGN KEY ("transactionId") REFERENCES public."FinancialTransaction"(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: FinancialDocument FinancialDocument_withdrawalRequestId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."FinancialDocument"
    ADD CONSTRAINT "FinancialDocument_withdrawalRequestId_fkey" FOREIGN KEY ("withdrawalRequestId") REFERENCES public."WithdrawalRequest"(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: FinancialTransaction FinancialTransaction_accountId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."FinancialTransaction"
    ADD CONSTRAINT "FinancialTransaction_accountId_fkey" FOREIGN KEY ("accountId") REFERENCES public."ClientAccount"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: FinancialTransaction FinancialTransaction_relatedId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."FinancialTransaction"
    ADD CONSTRAINT "FinancialTransaction_relatedId_fkey" FOREIGN KEY ("relatedId") REFERENCES public."FinancialTransaction"(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: LoginSession LoginSession_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."LoginSession"
    ADD CONSTRAINT "LoginSession_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: Notification Notification_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Notification"
    ADD CONSTRAINT "Notification_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: OtpChallenge OtpChallenge_accountId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."OtpChallenge"
    ADD CONSTRAINT "OtpChallenge_accountId_fkey" FOREIGN KEY ("accountId") REFERENCES public."ClientAccount"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: OtpChallenge OtpChallenge_depositRequestId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."OtpChallenge"
    ADD CONSTRAINT "OtpChallenge_depositRequestId_fkey" FOREIGN KEY ("depositRequestId") REFERENCES public."DepositRequest"(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: OtpChallenge OtpChallenge_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."OtpChallenge"
    ADD CONSTRAINT "OtpChallenge_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: OtpChallenge OtpChallenge_withdrawalRequestId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."OtpChallenge"
    ADD CONSTRAINT "OtpChallenge_withdrawalRequestId_fkey" FOREIGN KEY ("withdrawalRequestId") REFERENCES public."WithdrawalRequest"(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: RequestEvent RequestEvent_depositRequestId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RequestEvent"
    ADD CONSTRAINT "RequestEvent_depositRequestId_fkey" FOREIGN KEY ("depositRequestId") REFERENCES public."DepositRequest"(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: RequestEvent RequestEvent_withdrawalRequestId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RequestEvent"
    ADD CONSTRAINT "RequestEvent_withdrawalRequestId_fkey" FOREIGN KEY ("withdrawalRequestId") REFERENCES public."WithdrawalRequest"(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: RolePermission RolePermission_permissionId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RolePermission"
    ADD CONSTRAINT "RolePermission_permissionId_fkey" FOREIGN KEY ("permissionId") REFERENCES public."Permission"(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: RolePermission RolePermission_roleId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RolePermission"
    ADD CONSTRAINT "RolePermission_roleId_fkey" FOREIGN KEY ("roleId") REFERENCES public."Role"(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: SecurityEvent SecurityEvent_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SecurityEvent"
    ADD CONSTRAINT "SecurityEvent_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: User User_roleId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."User"
    ADD CONSTRAINT "User_roleId_fkey" FOREIGN KEY ("roleId") REFERENCES public."Role"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: WithdrawalRequest WithdrawalRequest_accountId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."WithdrawalRequest"
    ADD CONSTRAINT "WithdrawalRequest_accountId_fkey" FOREIGN KEY ("accountId") REFERENCES public."ClientAccount"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- PostgreSQL database dump complete
--

\unrestrict vixAtyp85BykJlRP5zRJEatdcyBMUjlPXXAgjZY2HSf0NcZis8px9dN33AhnyyK

