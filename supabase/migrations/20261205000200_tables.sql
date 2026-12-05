-- MVP tables (Phase 1 data model, docs/architecture/data-model.md).
-- Generated from packages/database/prisma/schema.prisma with `pnpm --filter @sutr/database ddl`,
-- then committed as a migration. From here on, change tables with new SQL migrations and keep the
-- Prisma schema in sync (ADR 003); never edit this file after it has been applied anywhere.

set search_path = app, extensions, public;

-- CreateEnum
CREATE TYPE "app"."org_role" AS ENUM ('owner', 'admin', 'buyer_member', 'supplier_member', 'finance_approver');

-- CreateEnum
CREATE TYPE "app"."platform_role" AS ENUM ('super_admin', 'ops_admin');

-- CreateEnum
CREATE TYPE "app"."org_status" AS ENUM ('active', 'suspended', 'closed');

-- CreateEnum
CREATE TYPE "app"."membership_status" AS ENUM ('active', 'suspended', 'removed');

-- CreateEnum
CREATE TYPE "app"."invitation_status" AS ENUM ('pending', 'accepted', 'revoked', 'expired');

-- CreateEnum
CREATE TYPE "app"."supplier_type" AS ENUM ('manufacturer', 'authorized_distributor', 'dealer', 'stockist', 'trader', 'fabricator', 'other');

-- CreateEnum
CREATE TYPE "app"."profile_status" AS ENUM ('draft', 'submitted', 'approved', 'rejected', 'suspended');

-- CreateEnum
CREATE TYPE "app"."verification_type" AS ENUM ('business_details_submitted', 'identity_verified', 'gst_checked', 'registration_checked', 'site_inspected', 'certification_validated', 'transaction_history');

-- CreateEnum
CREATE TYPE "app"."verification_status" AS ENUM ('pending', 'in_review', 'verified', 'rejected', 'expired', 'revoked');

-- CreateEnum
CREATE TYPE "app"."file_purpose" AS ENUM ('product_image', 'product_document', 'supplier_media', 'verification_document', 'rfq_attachment', 'quotation_attachment', 'message_attachment');

-- CreateEnum
CREATE TYPE "app"."file_status" AS ENUM ('pending_upload', 'uploaded', 'scanning', 'clean', 'infected', 'rejected', 'deleted');

-- CreateEnum
CREATE TYPE "app"."attribute_data_type" AS ENUM ('text', 'number', 'boolean', 'enum', 'range', 'dimension');

-- CreateEnum
CREATE TYPE "app"."price_type" AS ENUM ('fixed', 'range', 'starting_from', 'on_request', 'unavailable');

-- CreateEnum
CREATE TYPE "app"."availability" AS ENUM ('in_stock', 'made_to_order', 'limited', 'out_of_stock');

-- CreateEnum
CREATE TYPE "app"."product_status" AS ENUM ('draft', 'submitted', 'published', 'rejected', 'archived', 'suspended');

-- CreateEnum
CREATE TYPE "app"."media_kind" AS ENUM ('image', 'document');

-- CreateEnum
CREATE TYPE "app"."rfq_status" AS ENUM ('draft', 'open', 'sent', 'partially_quoted', 'fully_quoted', 'under_evaluation', 'shortlisted', 'awarded', 'closed', 'cancelled', 'expired');

-- CreateEnum
CREATE TYPE "app"."recipient_status" AS ENUM ('invited', 'viewed', 'accepted', 'declined', 'quoted', 'withdrawn');

-- CreateEnum
CREATE TYPE "app"."recipient_source" AS ENUM ('buyer_selected', 'platform_suggested');

-- CreateEnum
CREATE TYPE "app"."clarification_visibility" AS ENUM ('asker_only', 'all_recipients');

-- CreateEnum
CREATE TYPE "app"."quotation_status" AS ENUM ('draft', 'submitted', 'revised', 'viewed', 'shortlisted', 'rejected', 'awarded', 'withdrawn', 'expired');

-- CreateEnum
CREATE TYPE "app"."conversation_context" AS ENUM ('rfq', 'product', 'supplier');

-- CreateEnum
CREATE TYPE "app"."report_status" AS ENUM ('open', 'in_review', 'actioned', 'dismissed');

-- CreateEnum
CREATE TYPE "app"."notification_channel" AS ENUM ('in_app', 'email', 'push', 'sms');

-- CreateEnum
CREATE TYPE "app"."delivery_status" AS ENUM ('pending', 'sent', 'failed', 'skipped');

-- CreateEnum
CREATE TYPE "app"."consent_purpose" AS ENUM ('contact_phone', 'contact_email', 'contact_whatsapp', 'marketing', 'analytics');

-- CreateEnum
CREATE TYPE "app"."order_status" AS ENUM ('recorded', 'confirmed', 'fulfilled', 'cancelled');

-- CreateTable
CREATE TABLE "app"."users" (
    "id" UUID NOT NULL,
    "full_name" TEXT,
    "designation" TEXT,
    "phone_e164" TEXT,
    "email" CITEXT,
    "locale" TEXT NOT NULL DEFAULT 'en-IN',
    "timezone" TEXT NOT NULL DEFAULT 'Asia/Kolkata',
    "active_org_id" UUID,
    "status" TEXT NOT NULL DEFAULT 'active',
    "deletion_requested_at" TIMESTAMPTZ(6),
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "users_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."platform_admins" (
    "user_id" UUID NOT NULL,
    "role" "app"."platform_role" NOT NULL,
    "granted_by" UUID,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "platform_admins_pkey" PRIMARY KEY ("user_id")
);

-- CreateTable
CREATE TABLE "app"."consent_records" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "user_id" UUID NOT NULL,
    "purpose" "app"."consent_purpose" NOT NULL,
    "granted" BOOLEAN NOT NULL,
    "source" TEXT NOT NULL,
    "notice_version" TEXT NOT NULL,
    "ip" INET,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "consent_records_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."push_devices" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "user_id" UUID NOT NULL,
    "fcm_token" TEXT NOT NULL,
    "platform" TEXT NOT NULL,
    "user_agent" TEXT,
    "last_seen_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "push_devices_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."organizations" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "legal_name" TEXT NOT NULL,
    "display_name" TEXT NOT NULL,
    "slug" TEXT NOT NULL,
    "is_buyer" BOOLEAN NOT NULL DEFAULT true,
    "is_supplier" BOOLEAN NOT NULL DEFAULT false,
    "gstin" TEXT,
    "cin_or_llpin" TEXT,
    "udyam_number" TEXT,
    "website" TEXT,
    "status" "app"."org_status" NOT NULL DEFAULT 'active',
    "suspended_reason" TEXT,
    "created_by" UUID NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "organizations_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."organization_members" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "org_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "roles" "app"."org_role"[],
    "status" "app"."membership_status" NOT NULL DEFAULT 'active',
    "invited_by" UUID,
    "joined_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "organization_members_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."invitations" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "org_id" UUID NOT NULL,
    "email" CITEXT,
    "phone_e164" TEXT,
    "roles" "app"."org_role"[],
    "token_hash" TEXT NOT NULL,
    "status" "app"."invitation_status" NOT NULL DEFAULT 'pending',
    "invited_by" UUID NOT NULL,
    "expires_at" TIMESTAMPTZ(6) NOT NULL,
    "accepted_by" UUID,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "invitations_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."branches" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "org_id" UUID NOT NULL,
    "label" TEXT NOT NULL,
    "kind" TEXT NOT NULL,
    "line1" TEXT NOT NULL,
    "line2" TEXT,
    "city" TEXT NOT NULL,
    "district" TEXT,
    "state" TEXT NOT NULL,
    "pin_code" CHAR(6) NOT NULL,
    "location" geography(Point,4326),
    "is_primary" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "branches_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."supplier_profiles" (
    "org_id" UUID NOT NULL,
    "supplier_type" "app"."supplier_type" NOT NULL,
    "description" TEXT,
    "years_in_business" INTEGER,
    "contact_name" TEXT,
    "business_email" CITEXT,
    "business_phone_e164" TEXT,
    "show_phone_publicly" BOOLEAN NOT NULL DEFAULT false,
    "primary_branch_id" UUID,
    "export_markets" TEXT[],
    "brands_represented" TEXT[],
    "production_capacity" TEXT,
    "status" "app"."profile_status" NOT NULL DEFAULT 'draft',
    "onboarding_step" INTEGER NOT NULL DEFAULT 1,
    "completeness_score" INTEGER NOT NULL DEFAULT 0,
    "approved_at" TIMESTAMPTZ(6),
    "pilot_started_at" TIMESTAMPTZ(6),
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "supplier_profiles_pkey" PRIMARY KEY ("org_id")
);

-- CreateTable
CREATE TABLE "app"."supplier_categories" (
    "org_id" UUID NOT NULL,
    "category_id" UUID NOT NULL,
    "is_primary" BOOLEAN NOT NULL DEFAULT false,

    CONSTRAINT "supplier_categories_pkey" PRIMARY KEY ("org_id","category_id")
);

-- CreateTable
CREATE TABLE "app"."supplier_service_areas" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "org_id" UUID NOT NULL,
    "kind" TEXT NOT NULL,
    "branch_id" UUID,
    "radius_km" INTEGER,
    "district" TEXT,
    "state" TEXT,

    CONSTRAINT "supplier_service_areas_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."supplier_capabilities" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "org_id" UUID NOT NULL,
    "kind" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "details" TEXT,

    CONSTRAINT "supplier_capabilities_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."verification_cases" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "org_id" UUID NOT NULL,
    "type" "app"."verification_type" NOT NULL,
    "status" "app"."verification_status" NOT NULL DEFAULT 'pending',
    "source" TEXT,
    "verified_at" TIMESTAMPTZ(6),
    "expires_at" TIMESTAMPTZ(6),
    "reviewed_by" UUID,
    "decision_reason" TEXT,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "verification_cases_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."verification_documents" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "case_id" UUID NOT NULL,
    "org_id" UUID NOT NULL,
    "file_id" UUID NOT NULL,
    "doc_type" TEXT NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "verification_documents_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."verification_checks" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "case_id" UUID NOT NULL,
    "org_id" UUID NOT NULL,
    "check_type" TEXT NOT NULL,
    "provider" TEXT,
    "passed" BOOLEAN NOT NULL,
    "result" JSONB,
    "checked_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "verification_checks_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."files" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "owner_org_id" UUID NOT NULL,
    "uploaded_by" UUID NOT NULL,
    "purpose" "app"."file_purpose" NOT NULL,
    "bucket" TEXT NOT NULL,
    "object_path" TEXT NOT NULL,
    "original_name" TEXT NOT NULL,
    "mime_type" TEXT NOT NULL,
    "size_bytes" BIGINT NOT NULL,
    "sha256" TEXT,
    "status" "app"."file_status" NOT NULL DEFAULT 'pending_upload',
    "scanned_at" TIMESTAMPTZ(6),
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ(6),

    CONSTRAINT "files_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."categories" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "parent_id" UUID,
    "slug" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "path" TEXT NOT NULL,
    "depth" INTEGER NOT NULL,
    "is_leaf" BOOLEAN NOT NULL DEFAULT false,
    "taxonomy_version" TEXT NOT NULL,
    "display_order" INTEGER NOT NULL DEFAULT 0,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "categories_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."units" (
    "code" TEXT NOT NULL,
    "label" TEXT NOT NULL,
    "dimension" TEXT NOT NULL,
    "to_base_factor" DECIMAL(24,12) NOT NULL,
    "base_offset" DECIMAL(24,12) NOT NULL DEFAULT 0,

    CONSTRAINT "units_pkey" PRIMARY KEY ("code")
);

-- CreateTable
CREATE TABLE "app"."attribute_definitions" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "category_id" UUID NOT NULL,
    "key" TEXT NOT NULL,
    "label" TEXT NOT NULL,
    "data_type" "app"."attribute_data_type" NOT NULL,
    "unit_dimension" TEXT,
    "default_unit" TEXT,
    "is_required" BOOLEAN NOT NULL DEFAULT false,
    "is_filterable" BOOLEAN NOT NULL DEFAULT false,
    "is_searchable" BOOLEAN NOT NULL DEFAULT false,
    "is_comparable" BOOLEAN NOT NULL DEFAULT false,
    "validation" JSONB,
    "enum_options" JSONB,
    "synonyms" TEXT[],
    "display_order" INTEGER NOT NULL DEFAULT 0,
    "version" INTEGER NOT NULL DEFAULT 1,
    "is_active" BOOLEAN NOT NULL DEFAULT true,

    CONSTRAINT "attribute_definitions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."products" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "supplier_org_id" UUID NOT NULL,
    "category_id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "slug" TEXT NOT NULL,
    "sku" TEXT,
    "sku_normalized" TEXT,
    "brand" TEXT,
    "short_description" TEXT,
    "long_description" TEXT,
    "unit_code" TEXT NOT NULL,
    "price_type" "app"."price_type" NOT NULL DEFAULT 'on_request',
    "price_min_paise" BIGINT,
    "price_max_paise" BIGINT,
    "currency" CHAR(3) NOT NULL DEFAULT 'INR',
    "price_confirmed_at" TIMESTAMPTZ(6),
    "moq" DECIMAL(18,4),
    "availability" "app"."availability" NOT NULL DEFAULT 'made_to_order',
    "lead_time_days_min" INTEGER,
    "lead_time_days_max" INTEGER,
    "warranty" TEXT,
    "status" "app"."product_status" NOT NULL DEFAULT 'draft',
    "moderation_note" TEXT,
    "published_at" TIMESTAMPTZ(6),
    "created_by" UUID NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "products_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."product_attribute_values" (
    "product_id" UUID NOT NULL,
    "attribute_id" UUID NOT NULL,
    "supplier_org_id" UUID NOT NULL,
    "value_text" TEXT,
    "value_number" DECIMAL(24,6),
    "value_number_max" DECIMAL(24,6),
    "value_bool" BOOLEAN,
    "value_enum" TEXT,
    "unit_code" TEXT,
    "normalized_number" DECIMAL(24,6),
    "normalized_max" DECIMAL(24,6),

    CONSTRAINT "product_attribute_values_pkey" PRIMARY KEY ("product_id","attribute_id")
);

-- CreateTable
CREATE TABLE "app"."product_media" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "product_id" UUID NOT NULL,
    "supplier_org_id" UUID NOT NULL,
    "file_id" UUID NOT NULL,
    "kind" "app"."media_kind" NOT NULL,
    "position" INTEGER NOT NULL,
    "alt_text" TEXT,

    CONSTRAINT "product_media_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."product_search_documents" (
    "product_id" UUID NOT NULL,
    "supplier_org_id" UUID NOT NULL,
    "category_id" UUID NOT NULL,
    "category_path" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "sku_normalized" TEXT,
    "brand" TEXT,
    "supplier_name" TEXT NOT NULL,
    "supplier_type" "app"."supplier_type" NOT NULL,
    "verification_flags" TEXT[],
    "location" geography(Point,4326),
    "city" TEXT,
    "state" TEXT,
    "price_type" "app"."price_type" NOT NULL,
    "price_min_paise" BIGINT,
    "price_max_paise" BIGINT,
    "moq" DECIMAL(18,4),
    "availability" "app"."availability" NOT NULL,
    "lead_time_days_max" INTEGER,
    "attrs" JSONB NOT NULL,
    "tsv" tsvector NOT NULL,
    "completeness_score" INTEGER NOT NULL,
    "freshness_at" TIMESTAMPTZ(6) NOT NULL,
    "is_visible" BOOLEAN NOT NULL,
    "refreshed_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "product_search_documents_pkey" PRIMARY KEY ("product_id")
);

-- CreateTable
CREATE TABLE "app"."product_search_numbers" (
    "product_id" UUID NOT NULL,
    "attribute_id" UUID NOT NULL,
    "value_min" DECIMAL(24,6) NOT NULL,
    "value_max" DECIMAL(24,6) NOT NULL,

    CONSTRAINT "product_search_numbers_pkey" PRIMARY KEY ("product_id","attribute_id")
);

-- CreateTable
CREATE TABLE "app"."search_synonyms" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "category_id" UUID,
    "term" TEXT NOT NULL,
    "synonyms" TEXT[],

    CONSTRAINT "search_synonyms_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."search_events" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "user_id" UUID,
    "org_id" UUID,
    "anonymous_id" TEXT,
    "query" TEXT NOT NULL,
    "filters" JSONB NOT NULL,
    "result_count" INTEGER NOT NULL,
    "clicked_product_id" UUID,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "search_events_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."saved_products" (
    "org_id" UUID NOT NULL,
    "product_id" UUID NOT NULL,
    "saved_by" UUID NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "saved_products_pkey" PRIMARY KEY ("org_id","product_id")
);

-- CreateTable
CREATE TABLE "app"."saved_suppliers" (
    "org_id" UUID NOT NULL,
    "supplier_org_id" UUID NOT NULL,
    "saved_by" UUID NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "saved_suppliers_pkey" PRIMARY KEY ("org_id","supplier_org_id")
);

-- CreateTable
CREATE TABLE "app"."rfqs" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "number" TEXT NOT NULL,
    "buyer_org_id" UUID NOT NULL,
    "created_by" UUID NOT NULL,
    "title" TEXT NOT NULL,
    "category_id" UUID,
    "source_product_id" UUID,
    "delivery_branch_id" UUID,
    "delivery_city" TEXT NOT NULL,
    "delivery_state" TEXT NOT NULL,
    "delivery_pin_code" CHAR(6) NOT NULL,
    "delivery_location" geography(Point,4326),
    "required_by" DATE,
    "quote_deadline" TIMESTAMPTZ(6) NOT NULL,
    "notes" TEXT,
    "preferred_criteria" JSONB,
    "clarifications_public" BOOLEAN NOT NULL DEFAULT false,
    "share_buyer_phone" BOOLEAN NOT NULL DEFAULT false,
    "share_buyer_email" BOOLEAN NOT NULL DEFAULT false,
    "status" "app"."rfq_status" NOT NULL DEFAULT 'draft',
    "closure_reason" TEXT,
    "submitted_at" TIMESTAMPTZ(6),
    "awarded_quotation_id" UUID,
    "needs_review" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "rfqs_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."rfq_items" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "rfq_id" UUID NOT NULL,
    "buyer_org_id" UUID NOT NULL,
    "line_no" INTEGER NOT NULL,
    "product_id" UUID,
    "category_id" UUID,
    "description" TEXT NOT NULL,
    "quantity" DECIMAL(18,4) NOT NULL,
    "unit_code" TEXT NOT NULL,
    "specs" JSONB,

    CONSTRAINT "rfq_items_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."rfq_attachments" (
    "rfq_id" UUID NOT NULL,
    "file_id" UUID NOT NULL,
    "buyer_org_id" UUID NOT NULL,

    CONSTRAINT "rfq_attachments_pkey" PRIMARY KEY ("rfq_id","file_id")
);

-- CreateTable
CREATE TABLE "app"."rfq_recipients" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "rfq_id" UUID NOT NULL,
    "buyer_org_id" UUID NOT NULL,
    "supplier_org_id" UUID NOT NULL,
    "source" "app"."recipient_source" NOT NULL,
    "match_score" INTEGER,
    "status" "app"."recipient_status" NOT NULL DEFAULT 'invited',
    "decline_reason" TEXT,
    "notified_at" TIMESTAMPTZ(6),
    "viewed_at" TIMESTAMPTZ(6),
    "responded_at" TIMESTAMPTZ(6),
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "rfq_recipients_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."rfq_clarifications" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "rfq_id" UUID NOT NULL,
    "buyer_org_id" UUID NOT NULL,
    "supplier_org_id" UUID NOT NULL,
    "question" TEXT NOT NULL,
    "asked_by" UUID NOT NULL,
    "answer" TEXT,
    "answered_by" UUID,
    "visibility" "app"."clarification_visibility" NOT NULL DEFAULT 'asker_only',
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "answered_at" TIMESTAMPTZ(6),

    CONSTRAINT "rfq_clarifications_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."rfq_status_events" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "rfq_id" UUID NOT NULL,
    "buyer_org_id" UUID NOT NULL,
    "from_status" "app"."rfq_status",
    "to_status" "app"."rfq_status" NOT NULL,
    "actor_id" UUID,
    "reason" TEXT,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "rfq_status_events_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."quotations" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "number" TEXT NOT NULL,
    "rfq_id" UUID NOT NULL,
    "buyer_org_id" UUID NOT NULL,
    "supplier_org_id" UUID NOT NULL,
    "status" "app"."quotation_status" NOT NULL DEFAULT 'draft',
    "current_revision_no" INTEGER NOT NULL DEFAULT 0,
    "total_paise" BIGINT,
    "currency" CHAR(3) NOT NULL DEFAULT 'INR',
    "valid_until" TIMESTAMPTZ(6),
    "submitted_at" TIMESTAMPTZ(6),
    "buyer_viewed_at" TIMESTAMPTZ(6),
    "decision_reason" TEXT,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "quotations_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."quotation_revisions" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "quotation_id" UUID NOT NULL,
    "buyer_org_id" UUID NOT NULL,
    "supplier_org_id" UUID NOT NULL,
    "revision_no" INTEGER NOT NULL,
    "is_draft" BOOLEAN NOT NULL DEFAULT true,
    "subtotal_paise" BIGINT NOT NULL DEFAULT 0,
    "discount_paise" BIGINT NOT NULL DEFAULT 0,
    "tax_paise" BIGINT NOT NULL DEFAULT 0,
    "freight_paise" BIGINT NOT NULL DEFAULT 0,
    "other_charges_paise" BIGINT NOT NULL DEFAULT 0,
    "total_paise" BIGINT NOT NULL DEFAULT 0,
    "currency" CHAR(3) NOT NULL DEFAULT 'INR',
    "lead_time_days" INTEGER,
    "delivery_terms" TEXT,
    "payment_terms" TEXT,
    "warranty" TEXT,
    "valid_until" TIMESTAMPTZ(6),
    "notes" TEXT,
    "created_by" UUID NOT NULL,
    "submitted_at" TIMESTAMPTZ(6),
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "quotation_revisions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."quotation_items" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "revision_id" UUID NOT NULL,
    "buyer_org_id" UUID NOT NULL,
    "supplier_org_id" UUID NOT NULL,
    "rfq_item_id" UUID NOT NULL,
    "quantity" DECIMAL(18,4) NOT NULL,
    "unit_code" TEXT NOT NULL,
    "unit_price_paise" BIGINT NOT NULL,
    "tax_rate_bps" INTEGER NOT NULL,
    "line_total_paise" BIGINT NOT NULL,
    "moq" DECIMAL(18,4),
    "is_compliant" BOOLEAN NOT NULL DEFAULT true,
    "exceptions" TEXT,
    "offered_product_id" UUID,

    CONSTRAINT "quotation_items_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."quotation_attachments" (
    "revision_id" UUID NOT NULL,
    "file_id" UUID NOT NULL,
    "buyer_org_id" UUID NOT NULL,
    "supplier_org_id" UUID NOT NULL,

    CONSTRAINT "quotation_attachments_pkey" PRIMARY KEY ("revision_id","file_id")
);

-- CreateTable
CREATE TABLE "app"."orders" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "number" TEXT NOT NULL,
    "buyer_org_id" UUID NOT NULL,
    "supplier_org_id" UUID NOT NULL,
    "rfq_id" UUID,
    "quotation_id" UUID,
    "revision_id" UUID,
    "status" "app"."order_status" NOT NULL DEFAULT 'recorded',
    "total_paise" BIGINT NOT NULL,
    "currency" CHAR(3) NOT NULL DEFAULT 'INR',
    "buyer_po_number" TEXT,
    "notes" TEXT,
    "created_by" UUID NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "orders_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."conversations" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "context_type" "app"."conversation_context" NOT NULL,
    "rfq_id" UUID,
    "product_id" UUID,
    "supplier_org_id" UUID,
    "created_by_org_id" UUID NOT NULL,
    "last_message_at" TIMESTAMPTZ(6),
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "conversations_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."conversation_participants" (
    "conversation_id" UUID NOT NULL,
    "org_id" UUID NOT NULL,
    "joined_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "is_blocked" BOOLEAN NOT NULL DEFAULT false,

    CONSTRAINT "conversation_participants_pkey" PRIMARY KEY ("conversation_id","org_id")
);

-- CreateTable
CREATE TABLE "app"."conversation_reads" (
    "conversation_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "last_read_at" TIMESTAMPTZ(6) NOT NULL,

    CONSTRAINT "conversation_reads_pkey" PRIMARY KEY ("conversation_id","user_id")
);

-- CreateTable
CREATE TABLE "app"."messages" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "conversation_id" UUID NOT NULL,
    "sender_user_id" UUID NOT NULL,
    "sender_org_id" UUID NOT NULL,
    "body" TEXT NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "edited_at" TIMESTAMPTZ(6),
    "deleted_at" TIMESTAMPTZ(6),

    CONSTRAINT "messages_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."message_attachments" (
    "message_id" UUID NOT NULL,
    "file_id" UUID NOT NULL,

    CONSTRAINT "message_attachments_pkey" PRIMARY KEY ("message_id","file_id")
);

-- CreateTable
CREATE TABLE "app"."org_blocks" (
    "blocker_org_id" UUID NOT NULL,
    "blocked_org_id" UUID NOT NULL,
    "created_by" UUID NOT NULL,
    "reason" TEXT,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "org_blocks_pkey" PRIMARY KEY ("blocker_org_id","blocked_org_id")
);

-- CreateTable
CREATE TABLE "app"."crm_contacts" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "supplier_org_id" UUID NOT NULL,
    "buyer_org_id" UUID,
    "name" TEXT NOT NULL,
    "notes" TEXT,
    "source" TEXT NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "crm_contacts_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."crm_tasks" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "supplier_org_id" UUID NOT NULL,
    "contact_id" UUID,
    "title" TEXT NOT NULL,
    "due_at" TIMESTAMPTZ(6) NOT NULL,
    "done_at" TIMESTAMPTZ(6),
    "assigned_to" UUID,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "crm_tasks_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."audit_events" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "actor_id" UUID,
    "actor_org_id" UUID,
    "is_platform_admin" BOOLEAN NOT NULL DEFAULT false,
    "org_id" UUID,
    "action" TEXT NOT NULL,
    "target_type" TEXT NOT NULL,
    "target_id" UUID NOT NULL,
    "before" JSONB,
    "after" JSONB,
    "reason" TEXT,
    "ip" INET,
    "request_id" TEXT,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "audit_events_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."notifications" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "user_id" UUID NOT NULL,
    "org_id" UUID,
    "type" TEXT NOT NULL,
    "title" TEXT NOT NULL,
    "body" TEXT NOT NULL,
    "link" TEXT,
    "data" JSONB,
    "event_key" TEXT NOT NULL,
    "read_at" TIMESTAMPTZ(6),
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "notifications_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."notification_deliveries" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "notification_id" UUID NOT NULL,
    "channel" "app"."notification_channel" NOT NULL,
    "status" "app"."delivery_status" NOT NULL DEFAULT 'pending',
    "attempts" INTEGER NOT NULL DEFAULT 0,
    "provider_message_id" TEXT,
    "last_error" TEXT,
    "sent_at" TIMESTAMPTZ(6),
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "notification_deliveries_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."notification_preferences" (
    "user_id" UUID NOT NULL,
    "type" TEXT NOT NULL,
    "channel" "app"."notification_channel" NOT NULL,
    "enabled" BOOLEAN NOT NULL,
    "digest" BOOLEAN NOT NULL DEFAULT false,
    "quiet_hours" JSONB,

    CONSTRAINT "notification_preferences_pkey" PRIMARY KEY ("user_id","type","channel")
);

-- CreateTable
CREATE TABLE "app"."reports" (
    "id" UUID NOT NULL DEFAULT app.uuidv7(),
    "reporter_id" UUID NOT NULL,
    "reporter_org_id" UUID NOT NULL,
    "target_type" TEXT NOT NULL,
    "target_id" UUID NOT NULL,
    "reason" TEXT NOT NULL,
    "details" TEXT,
    "status" "app"."report_status" NOT NULL DEFAULT 'open',
    "handled_by" UUID,
    "resolution" TEXT,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "resolved_at" TIMESTAMPTZ(6),

    CONSTRAINT "reports_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app"."feature_flags" (
    "key" TEXT NOT NULL,
    "description" TEXT,
    "enabled" BOOLEAN NOT NULL DEFAULT false,
    "rules" JSONB,
    "updated_by" UUID,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "feature_flags_pkey" PRIMARY KEY ("key")
);

-- CreateTable
CREATE TABLE "app"."document_counters" (
    "kind" TEXT NOT NULL,
    "year" INTEGER NOT NULL,
    "last_value" INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT "document_counters_pkey" PRIMARY KEY ("kind","year")
);

-- CreateTable
CREATE TABLE "app"."rate_limit_buckets" (
    "key" TEXT NOT NULL,
    "window_start" TIMESTAMPTZ(6) NOT NULL,
    "count" INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT "rate_limit_buckets_pkey" PRIMARY KEY ("key","window_start")
);

-- CreateIndex
CREATE INDEX "consent_records_user_id_purpose_created_at_idx" ON "app"."consent_records"("user_id", "purpose", "created_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "push_devices_fcm_token_key" ON "app"."push_devices"("fcm_token");

-- CreateIndex
CREATE INDEX "push_devices_user_id_idx" ON "app"."push_devices"("user_id");

-- CreateIndex
CREATE UNIQUE INDEX "organizations_slug_key" ON "app"."organizations"("slug");

-- CreateIndex
CREATE UNIQUE INDEX "organizations_gstin_key" ON "app"."organizations"("gstin");

-- CreateIndex
CREATE INDEX "organization_members_user_id_status_idx" ON "app"."organization_members"("user_id", "status");

-- CreateIndex
CREATE UNIQUE INDEX "organization_members_org_id_user_id_key" ON "app"."organization_members"("org_id", "user_id");

-- CreateIndex
CREATE UNIQUE INDEX "invitations_token_hash_key" ON "app"."invitations"("token_hash");

-- CreateIndex
CREATE INDEX "invitations_org_id_status_idx" ON "app"."invitations"("org_id", "status");

-- CreateIndex
CREATE INDEX "branches_org_id_idx" ON "app"."branches"("org_id");

-- CreateIndex
CREATE INDEX "supplier_profiles_status_idx" ON "app"."supplier_profiles"("status");

-- CreateIndex
CREATE INDEX "supplier_categories_category_id_idx" ON "app"."supplier_categories"("category_id");

-- CreateIndex
CREATE INDEX "supplier_service_areas_org_id_idx" ON "app"."supplier_service_areas"("org_id");

-- CreateIndex
CREATE INDEX "supplier_service_areas_state_district_idx" ON "app"."supplier_service_areas"("state", "district");

-- CreateIndex
CREATE INDEX "supplier_capabilities_org_id_idx" ON "app"."supplier_capabilities"("org_id");

-- CreateIndex
CREATE INDEX "verification_cases_org_id_type_idx" ON "app"."verification_cases"("org_id", "type");

-- CreateIndex
CREATE INDEX "verification_cases_status_created_at_idx" ON "app"."verification_cases"("status", "created_at");

-- CreateIndex
CREATE INDEX "verification_documents_case_id_idx" ON "app"."verification_documents"("case_id");

-- CreateIndex
CREATE INDEX "verification_checks_case_id_idx" ON "app"."verification_checks"("case_id");

-- CreateIndex
CREATE INDEX "files_owner_org_id_purpose_idx" ON "app"."files"("owner_org_id", "purpose");

-- CreateIndex
CREATE INDEX "files_status_created_at_idx" ON "app"."files"("status", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "files_bucket_object_path_key" ON "app"."files"("bucket", "object_path");

-- CreateIndex
CREATE UNIQUE INDEX "categories_slug_key" ON "app"."categories"("slug");

-- CreateIndex
CREATE INDEX "categories_parent_id_idx" ON "app"."categories"("parent_id");

-- CreateIndex
CREATE INDEX "categories_path_idx" ON "app"."categories"("path");

-- CreateIndex
CREATE UNIQUE INDEX "attribute_definitions_category_id_key_key" ON "app"."attribute_definitions"("category_id", "key");

-- CreateIndex
CREATE UNIQUE INDEX "products_slug_key" ON "app"."products"("slug");

-- CreateIndex
CREATE INDEX "products_supplier_org_id_status_idx" ON "app"."products"("supplier_org_id", "status");

-- CreateIndex
CREATE INDEX "products_supplier_org_id_sku_normalized_idx" ON "app"."products"("supplier_org_id", "sku_normalized");

-- CreateIndex
CREATE INDEX "products_category_id_status_idx" ON "app"."products"("category_id", "status");

-- CreateIndex
CREATE INDEX "products_status_created_at_idx" ON "app"."products"("status", "created_at");

-- CreateIndex
CREATE INDEX "product_attribute_values_attribute_id_normalized_number_idx" ON "app"."product_attribute_values"("attribute_id", "normalized_number");

-- CreateIndex
CREATE INDEX "product_attribute_values_attribute_id_value_enum_idx" ON "app"."product_attribute_values"("attribute_id", "value_enum");

-- CreateIndex
CREATE INDEX "product_media_product_id_position_idx" ON "app"."product_media"("product_id", "position");

-- CreateIndex
CREATE INDEX "product_search_documents_category_id_is_visible_idx" ON "app"."product_search_documents"("category_id", "is_visible");

-- CreateIndex
CREATE INDEX "product_search_documents_supplier_org_id_idx" ON "app"."product_search_documents"("supplier_org_id");

-- CreateIndex
CREATE INDEX "product_search_numbers_attribute_id_value_min_value_max_idx" ON "app"."product_search_numbers"("attribute_id", "value_min", "value_max");

-- CreateIndex
CREATE UNIQUE INDEX "search_synonyms_category_id_term_key" ON "app"."search_synonyms"("category_id", "term");

-- CreateIndex
CREATE INDEX "search_events_user_id_created_at_idx" ON "app"."search_events"("user_id", "created_at" DESC);

-- CreateIndex
CREATE INDEX "search_events_created_at_idx" ON "app"."search_events"("created_at");

-- CreateIndex
CREATE UNIQUE INDEX "rfqs_number_key" ON "app"."rfqs"("number");

-- CreateIndex
CREATE UNIQUE INDEX "rfqs_awarded_quotation_id_key" ON "app"."rfqs"("awarded_quotation_id");

-- CreateIndex
CREATE INDEX "rfqs_buyer_org_id_status_created_at_idx" ON "app"."rfqs"("buyer_org_id", "status", "created_at" DESC);

-- CreateIndex
CREATE INDEX "rfqs_status_quote_deadline_idx" ON "app"."rfqs"("status", "quote_deadline");

-- CreateIndex
CREATE UNIQUE INDEX "rfq_items_rfq_id_line_no_key" ON "app"."rfq_items"("rfq_id", "line_no");

-- CreateIndex
CREATE INDEX "rfq_recipients_supplier_org_id_status_created_at_idx" ON "app"."rfq_recipients"("supplier_org_id", "status", "created_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "rfq_recipients_rfq_id_supplier_org_id_key" ON "app"."rfq_recipients"("rfq_id", "supplier_org_id");

-- CreateIndex
CREATE INDEX "rfq_clarifications_rfq_id_created_at_idx" ON "app"."rfq_clarifications"("rfq_id", "created_at");

-- CreateIndex
CREATE INDEX "rfq_status_events_rfq_id_created_at_idx" ON "app"."rfq_status_events"("rfq_id", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "quotations_number_key" ON "app"."quotations"("number");

-- CreateIndex
CREATE INDEX "quotations_rfq_id_status_idx" ON "app"."quotations"("rfq_id", "status");

-- CreateIndex
CREATE INDEX "quotations_supplier_org_id_status_updated_at_idx" ON "app"."quotations"("supplier_org_id", "status", "updated_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "quotations_rfq_id_supplier_org_id_key" ON "app"."quotations"("rfq_id", "supplier_org_id");

-- CreateIndex
CREATE UNIQUE INDEX "quotation_revisions_quotation_id_revision_no_key" ON "app"."quotation_revisions"("quotation_id", "revision_no");

-- CreateIndex
CREATE UNIQUE INDEX "quotation_items_revision_id_rfq_item_id_key" ON "app"."quotation_items"("revision_id", "rfq_item_id");

-- CreateIndex
CREATE UNIQUE INDEX "orders_number_key" ON "app"."orders"("number");

-- CreateIndex
CREATE INDEX "orders_buyer_org_id_created_at_idx" ON "app"."orders"("buyer_org_id", "created_at" DESC);

-- CreateIndex
CREATE INDEX "orders_supplier_org_id_created_at_idx" ON "app"."orders"("supplier_org_id", "created_at" DESC);

-- CreateIndex
CREATE INDEX "conversations_rfq_id_idx" ON "app"."conversations"("rfq_id");

-- CreateIndex
CREATE INDEX "conversation_participants_org_id_conversation_id_idx" ON "app"."conversation_participants"("org_id", "conversation_id");

-- CreateIndex
CREATE INDEX "messages_conversation_id_created_at_idx" ON "app"."messages"("conversation_id", "created_at");

-- CreateIndex
CREATE INDEX "crm_contacts_supplier_org_id_idx" ON "app"."crm_contacts"("supplier_org_id");

-- CreateIndex
CREATE INDEX "crm_tasks_supplier_org_id_done_at_due_at_idx" ON "app"."crm_tasks"("supplier_org_id", "done_at", "due_at");

-- CreateIndex
CREATE INDEX "audit_events_org_id_created_at_idx" ON "app"."audit_events"("org_id", "created_at" DESC);

-- CreateIndex
CREATE INDEX "audit_events_target_type_target_id_idx" ON "app"."audit_events"("target_type", "target_id");

-- CreateIndex
CREATE INDEX "audit_events_actor_id_created_at_idx" ON "app"."audit_events"("actor_id", "created_at" DESC);

-- CreateIndex
CREATE INDEX "notifications_user_id_read_at_created_at_idx" ON "app"."notifications"("user_id", "read_at", "created_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "notifications_user_id_event_key_key" ON "app"."notifications"("user_id", "event_key");

-- CreateIndex
CREATE INDEX "notification_deliveries_status_created_at_idx" ON "app"."notification_deliveries"("status", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "notification_deliveries_notification_id_channel_key" ON "app"."notification_deliveries"("notification_id", "channel");

-- CreateIndex
CREATE INDEX "reports_status_created_at_idx" ON "app"."reports"("status", "created_at");

-- CreateIndex
CREATE INDEX "reports_target_type_target_id_idx" ON "app"."reports"("target_type", "target_id");

-- AddForeignKey
ALTER TABLE "app"."users" ADD CONSTRAINT "users_active_org_id_fkey" FOREIGN KEY ("active_org_id") REFERENCES "app"."organizations"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."platform_admins" ADD CONSTRAINT "platform_admins_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "app"."users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."consent_records" ADD CONSTRAINT "consent_records_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "app"."users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."push_devices" ADD CONSTRAINT "push_devices_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "app"."users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."organization_members" ADD CONSTRAINT "organization_members_org_id_fkey" FOREIGN KEY ("org_id") REFERENCES "app"."organizations"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."organization_members" ADD CONSTRAINT "organization_members_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "app"."users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."invitations" ADD CONSTRAINT "invitations_org_id_fkey" FOREIGN KEY ("org_id") REFERENCES "app"."organizations"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."branches" ADD CONSTRAINT "branches_org_id_fkey" FOREIGN KEY ("org_id") REFERENCES "app"."organizations"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."supplier_profiles" ADD CONSTRAINT "supplier_profiles_org_id_fkey" FOREIGN KEY ("org_id") REFERENCES "app"."organizations"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."supplier_categories" ADD CONSTRAINT "supplier_categories_org_id_fkey" FOREIGN KEY ("org_id") REFERENCES "app"."supplier_profiles"("org_id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."supplier_categories" ADD CONSTRAINT "supplier_categories_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "app"."categories"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."supplier_service_areas" ADD CONSTRAINT "supplier_service_areas_org_id_fkey" FOREIGN KEY ("org_id") REFERENCES "app"."supplier_profiles"("org_id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."supplier_capabilities" ADD CONSTRAINT "supplier_capabilities_org_id_fkey" FOREIGN KEY ("org_id") REFERENCES "app"."supplier_profiles"("org_id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."verification_cases" ADD CONSTRAINT "verification_cases_org_id_fkey" FOREIGN KEY ("org_id") REFERENCES "app"."organizations"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."verification_documents" ADD CONSTRAINT "verification_documents_case_id_fkey" FOREIGN KEY ("case_id") REFERENCES "app"."verification_cases"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."verification_documents" ADD CONSTRAINT "verification_documents_file_id_fkey" FOREIGN KEY ("file_id") REFERENCES "app"."files"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."verification_checks" ADD CONSTRAINT "verification_checks_case_id_fkey" FOREIGN KEY ("case_id") REFERENCES "app"."verification_cases"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."files" ADD CONSTRAINT "files_owner_org_id_fkey" FOREIGN KEY ("owner_org_id") REFERENCES "app"."organizations"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."categories" ADD CONSTRAINT "categories_parent_id_fkey" FOREIGN KEY ("parent_id") REFERENCES "app"."categories"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."attribute_definitions" ADD CONSTRAINT "attribute_definitions_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "app"."categories"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."products" ADD CONSTRAINT "products_supplier_org_id_fkey" FOREIGN KEY ("supplier_org_id") REFERENCES "app"."organizations"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."products" ADD CONSTRAINT "products_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "app"."categories"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."product_attribute_values" ADD CONSTRAINT "product_attribute_values_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "app"."products"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."product_attribute_values" ADD CONSTRAINT "product_attribute_values_attribute_id_fkey" FOREIGN KEY ("attribute_id") REFERENCES "app"."attribute_definitions"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."product_media" ADD CONSTRAINT "product_media_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "app"."products"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."product_media" ADD CONSTRAINT "product_media_file_id_fkey" FOREIGN KEY ("file_id") REFERENCES "app"."files"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."product_search_documents" ADD CONSTRAINT "product_search_documents_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "app"."products"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."product_search_numbers" ADD CONSTRAINT "product_search_numbers_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "app"."product_search_documents"("product_id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."search_synonyms" ADD CONSTRAINT "search_synonyms_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "app"."categories"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."rfqs" ADD CONSTRAINT "rfqs_buyer_org_id_fkey" FOREIGN KEY ("buyer_org_id") REFERENCES "app"."organizations"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."rfqs" ADD CONSTRAINT "rfqs_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "app"."categories"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."rfqs" ADD CONSTRAINT "rfqs_awarded_quotation_id_fkey" FOREIGN KEY ("awarded_quotation_id") REFERENCES "app"."quotations"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."rfq_items" ADD CONSTRAINT "rfq_items_rfq_id_fkey" FOREIGN KEY ("rfq_id") REFERENCES "app"."rfqs"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."rfq_attachments" ADD CONSTRAINT "rfq_attachments_rfq_id_fkey" FOREIGN KEY ("rfq_id") REFERENCES "app"."rfqs"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."rfq_attachments" ADD CONSTRAINT "rfq_attachments_file_id_fkey" FOREIGN KEY ("file_id") REFERENCES "app"."files"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."rfq_recipients" ADD CONSTRAINT "rfq_recipients_rfq_id_fkey" FOREIGN KEY ("rfq_id") REFERENCES "app"."rfqs"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."rfq_recipients" ADD CONSTRAINT "rfq_recipients_supplier_org_id_fkey" FOREIGN KEY ("supplier_org_id") REFERENCES "app"."organizations"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."rfq_clarifications" ADD CONSTRAINT "rfq_clarifications_rfq_id_fkey" FOREIGN KEY ("rfq_id") REFERENCES "app"."rfqs"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."rfq_status_events" ADD CONSTRAINT "rfq_status_events_rfq_id_fkey" FOREIGN KEY ("rfq_id") REFERENCES "app"."rfqs"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."quotations" ADD CONSTRAINT "quotations_rfq_id_fkey" FOREIGN KEY ("rfq_id") REFERENCES "app"."rfqs"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."quotations" ADD CONSTRAINT "quotations_supplier_org_id_fkey" FOREIGN KEY ("supplier_org_id") REFERENCES "app"."organizations"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."quotation_revisions" ADD CONSTRAINT "quotation_revisions_quotation_id_fkey" FOREIGN KEY ("quotation_id") REFERENCES "app"."quotations"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."quotation_items" ADD CONSTRAINT "quotation_items_revision_id_fkey" FOREIGN KEY ("revision_id") REFERENCES "app"."quotation_revisions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."quotation_items" ADD CONSTRAINT "quotation_items_rfq_item_id_fkey" FOREIGN KEY ("rfq_item_id") REFERENCES "app"."rfq_items"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."quotation_attachments" ADD CONSTRAINT "quotation_attachments_revision_id_fkey" FOREIGN KEY ("revision_id") REFERENCES "app"."quotation_revisions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."quotation_attachments" ADD CONSTRAINT "quotation_attachments_file_id_fkey" FOREIGN KEY ("file_id") REFERENCES "app"."files"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."conversation_participants" ADD CONSTRAINT "conversation_participants_conversation_id_fkey" FOREIGN KEY ("conversation_id") REFERENCES "app"."conversations"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."messages" ADD CONSTRAINT "messages_conversation_id_fkey" FOREIGN KEY ("conversation_id") REFERENCES "app"."conversations"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."message_attachments" ADD CONSTRAINT "message_attachments_message_id_fkey" FOREIGN KEY ("message_id") REFERENCES "app"."messages"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."message_attachments" ADD CONSTRAINT "message_attachments_file_id_fkey" FOREIGN KEY ("file_id") REFERENCES "app"."files"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."crm_tasks" ADD CONSTRAINT "crm_tasks_contact_id_fkey" FOREIGN KEY ("contact_id") REFERENCES "app"."crm_contacts"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."notifications" ADD CONSTRAINT "notifications_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "app"."users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."notification_deliveries" ADD CONSTRAINT "notification_deliveries_notification_id_fkey" FOREIGN KEY ("notification_id") REFERENCES "app"."notifications"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app"."notification_preferences" ADD CONSTRAINT "notification_preferences_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "app"."users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

