-- Silver layer setup: creates the six silver tables and their indexes.
-- Run once before the first load, or to rebuild the silver schema from scratch.
-- WARNING: drops and recreates the tables, so all silver data is lost.
-- Loading is done by silver.load_silver (load_silver.sql).
USE AirbnbDWH;
GO

IF OBJECT_ID('silver.listings') IS NOT NULL DROP TABLE silver.listings;
CREATE TABLE silver.listings (
    listing_id                   BIGINT        NOT NULL PRIMARY KEY,
    listing_name                 NVARCHAR(300) NULL,
    scraped_date                 DATE          NULL,
    host_id                      BIGINT        NULL,
    host_tenure_months           INT           NULL,
    is_superhost                 BIT           NULL,
    host_identity_verified       BIT           NULL,
    calculated_host_listings     INT           NULL,
    neighbourhood                NVARCHAR(200) NULL,
    latitude                     DECIMAL(9,6)  NULL,
    longitude                    DECIMAL(9,6)  NULL,
    property_type                NVARCHAR(100) NULL,
    room_type                    NVARCHAR(50)  NULL,
    accommodates                 INT           NULL,
    bedrooms                     INT           NULL,
    beds                         INT           NULL,
    bathrooms                    DECIMAL(4,1)  NULL,
    bathrooms_is_shared          BIT           NULL,
    price                        DECIMAL(12,2) NULL,
    minimum_nights               INT           NULL,
    maximum_nights               INT           NULL,
    has_availability             BIT           NULL,
    availability_30              INT           NULL,
    availability_90              INT           NULL,
    availability_365             INT           NULL,
    number_of_reviews            INT           NULL,
    number_of_reviews_ltm        INT           NULL,
    first_review                 DATE          NULL,
    last_review                  DATE          NULL,
    reviews_per_month            DECIMAL(6,2)  NULL,
    review_scores_rating         DECIMAL(4,2)  NULL,
    review_scores_accuracy       DECIMAL(4,2)  NULL,
    review_scores_cleanliness    DECIMAL(4,2)  NULL,
    review_scores_checkin        DECIMAL(4,2)  NULL,
    review_scores_communication  DECIMAL(4,2)  NULL,
    review_scores_location       DECIMAL(4,2)  NULL,
    review_scores_value          DECIMAL(4,2)  NULL,
    license_status               NVARCHAR(20)  NULL,
    is_price_outlier             BIT           NOT NULL DEFAULT 0,
    is_active                    BIT           NOT NULL DEFAULT 0,
    is_long_min_stay             BIT           NOT NULL DEFAULT 0,
    dwh_load_date                DATETIME2     NOT NULL DEFAULT SYSDATETIME()
);
GO

IF OBJECT_ID('silver.listing_amenities') IS NOT NULL DROP TABLE silver.listing_amenities;
CREATE TABLE silver.listing_amenities (
    listing_id BIGINT        NOT NULL,
    amenity    NVARCHAR(300) NOT NULL
);
GO

CREATE CLUSTERED INDEX cix_listing_amenities ON silver.listing_amenities (listing_id);
GO

IF OBJECT_ID('silver.listing_features') IS NOT NULL DROP TABLE silver.listing_features;
CREATE TABLE silver.listing_features (
    listing_id           BIGINT NOT NULL PRIMARY KEY,
    has_wifi             INT    NULL,
    has_air_conditioning INT    NULL,
    has_kitchen          INT    NULL,
    has_washer           INT    NULL,
    has_parking          INT    NULL,
    has_pool             INT    NULL,
    has_balcony          INT    NULL
);
GO

IF OBJECT_ID('silver.calendar') IS NOT NULL DROP TABLE silver.calendar;
CREATE TABLE silver.calendar (
    listing_id     BIGINT  NOT NULL,
    calendar_date  DATE    NOT NULL,
    is_available   BIT     NOT NULL,
    minimum_nights INT     NULL,
    maximum_nights INT     NULL
);
GO

CREATE CLUSTERED COLUMNSTORE INDEX ccix_calendar ON silver.calendar;
GO

IF OBJECT_ID('silver.reviews') IS NOT NULL DROP TABLE silver.reviews;
CREATE TABLE silver.reviews (
    review_id      BIGINT        NOT NULL PRIMARY KEY,
    listing_id     BIGINT        NOT NULL,
    review_date    DATE          NOT NULL,
    reviewer_id    BIGINT        NULL,
    comment_text   NVARCHAR(MAX) NULL,
    comment_length INT           NULL
);
GO

CREATE NONCLUSTERED INDEX ix_reviews_listing ON silver.reviews (listing_id) INCLUDE (review_date);
GO

IF OBJECT_ID('silver.neighbourhoods') IS NOT NULL DROP TABLE silver.neighbourhoods;
CREATE TABLE silver.neighbourhoods (
    neighbourhood_group NVARCHAR(200) NULL,
    neighbourhood       NVARCHAR(200) NULL
);
GO