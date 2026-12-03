/****** Object:  View [filemgr].[VW_PRECLOSE_METADATA]    Script Date: 10/15/2026 8:34:19 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


--SELECT * FROM [filemgr].[VW_PRECLOSE_METADATA]
 CREATE OR ALTER VIEW [filemgr].[VW_PRECLOSE_METADATA]
AS
SELECT

    -- ========================================
    -- AUDIT KEYS
    -- SourceFileId is the single Informatica lookup key
    -- Replaces our FILE_TRANSFER_ID
    -- ========================================
    sf.SourceFileId,
    sf.PublicId                             AS SourceFilePublicId,
    --sf.ShortId                              AS SourceFileShortId,
    sf.FileNumber                           AS SourceFileNumber,
    sf.StatusId                             AS SourceFileStatusId,
    sfs.Code                                AS SourceFileStatus,
    sf.OrchestrationInstanceId,

    -- Reprocessing — replaces our SupersededBy
    sf.ReplacesSourceFileId,

    -- ========================================
    -- FEED CONFIG (= our routing config)
    -- Replaces CONFIG.FILE_ROUTING
    -- ========================================
    f.FeedId,
    f.PublicId                              AS FeedPublicId,
    --f.ShortId                               AS FeedShortId,
    f.StatusId                              AS FeedStatusId,
    fs.Code                                 AS FeedStatus,
    f.IsConfigurationLocked,

    -- ========================================
    -- DOMAIN
    -- Replaces REFERENCE.DOMAIN
    -- ========================================
    fd.DomainId,
    fd.Code                                 AS DomainCode,
    fd.Name                                 AS DomainName,

    -- ========================================
    -- PROCESS TYPE (= our file type)
    -- Replaces REFERENCE.FILE_TYPE
    -- Includes BronzeSnowflakeTableName — locked per process type
    -- ========================================
    pt.ProcessTypeId,
    pt.Code                                 AS ProcessTypeCode,
    pt.Name                                 AS ProcessTypeName,
    pt.BronzeSnowflakeTableName,            -- e.g. PRE_SALES_TAPE — locked

    -- ========================================
    -- FILE FORMAT
    -- Replaces REFERENCE.FILE_FORMAT
    -- ========================================
    ff.FileFormatId,
    ff.Code                                 AS FileFormatCode,
    ff.Name                                 AS FileFormatName,

    -- ========================================
    -- FEED PROCESSOR (= our pipeline definition)
    -- File pattern and processor config per feed
    -- Replaces CONFIG.PIPELINE_DEFINITION
    -- ========================================
    fpr.FeedProcessorId,
    fpr.FileNamePattern,
    fpr.NormalizedFileNamePattern,
    fpr.ConfigurationJson,

    -- ========================================
    -- FILE LOCATION + STORAGE ROUTE
    -- Replaces DOMAIN_AZURE_CONFIG
    -- RootPath is the source folder for this feed
    -- ========================================
    fl.FileLocationId,
    fl.RootPath                             AS SourceRootPath,

    -- Storage Route — inbound/outbound containers + folders
    sr.Code                                 AS StorageRouteCode,
    sr.LandingFolderName,
    sr.ArchiveFolderName,
    sr.ErrorFolderName,

    -- ========================================
    -- INBOUND CONTAINER (source — ingestion-source)
    -- ========================================
    sc_in.ContainerName                     AS InboundContainerName,
    sc_in.SnowflakeStage                    AS InboundSnowflakeStage,

    -- ========================================
    -- OUTBOUND CONTAINER (landing — ingestion-landing)
    -- Replaces TARGET_CONTAINER
    -- SnowflakeStage — replaces REFERENCE.SNOWFLAKE_STAGE
    -- ========================================
    sc_out.ContainerName                    AS OutboundContainerName,
    sc_out.SnowflakeStage                   AS SnowflakeStage,

    -- ========================================
    -- STORAGE ENDPOINT (Azure storage account)
    -- New — no equivalent in our previous design
    -- ========================================
    se.StorageAccountName,

    -- Full landing path for Informatica COPY INTO
    -- TARGET_FOLDER + STANDARDIZED_FILE_NAME
    sr.LandingFolderName + '/' 
        + CAST(sf.FileNumber AS VARCHAR(20)) 
        + '.csv'                            AS LandingFilePath,

    -- ========================================
    -- INGESTED BLOB (original file details)
    -- Replaces ORIGINAL_PATH + ORIGINAL_FILE_NAME
    -- Includes file hash for reprocessing
    -- ========================================
    ib.IngestedBlobId,
    ib.BlobPath                             AS BlobPath,
    ib.OriginalBlobPath                     AS OriginalBlobPath,
    ib.OriginalFileName                     AS OriginalFileName,
    ib.ContentLength                        AS FileSizeBytes,
    ib.ContentHash                          AS FileContentHash,
    ib.ReceivedDate                         AS DetectedTs,
    ib.BlobUploadedDate                     AS MovedTs,
    ib.DetectedFormatId,

    -- ========================================
    -- PRE-CLOSE FEED (deal attributes)
    -- Replaces [dt].[DealPurchase]
    -- Extension table — NULL for non-Pre-Close feeds
    -- PartyGroupId — solves Bronze schema naming
    -- ========================================
    pcf.PartyGroupId,
    pcf.DealId,
	pcf.DealNumber,
    pcf.PurchaseNumber,
    pcf.SubPoolNumber,
	pcf.SnapshotDate,

    -- ========================================
    -- FEED PROCESSOR EXECUTION
    -- New concept — tracks execution instance
    -- Supports hierarchical execution (multi-tab Excel)
    -- ========================================
    fpe.FeedProcessorExecutionId,
    fpe.SourceMemberPath,                   -- tab/member path for Excel
    fpe.ExecutionStatusId,
    fpes.Code                               AS ExecutionStatus,
    fpe.StartedDate,
    fpe.CompletedDate,
    fpe.FailureMessage,

    -- ========================================
    -- DESTINATION FILE
    -- Replaces AUDIT.FILE_TRANSFER_DESTINATION
    -- ========================================
    df.DestinationFileId,
    df.BlobPath                             AS DestinationBlobPath,
    df.ContentHash                          AS DestinationContentHash,
    df.FileNumber                           AS DestinationFileNumber,
	df.FileName								AS DestinationFileName

FROM filemgr.SourceFile sf

-- Source file status
JOIN filemgr.SourceFileStatus sfs
    ON sf.StatusId = sfs.SourceFileStatusId

-- Ingested blob — original file details
JOIN filemgr.IngestedBlob ib
    ON sf.IngestedBlobId = ib.IngestedBlobId

-- Feed — routing config
LEFT JOIN filemgr.Feed f
    ON sf.FeedId = f.FeedId

-- Feed status
LEFT JOIN filemgr.FeedStatus fs
    ON f.StatusId = fs.FeedStatusId

-- Process type — file type + Bronze table name
LEFT JOIN filemgr.ProcessType pt
    ON f.ProcessTypeId = pt.ProcessTypeId

-- Domain
LEFT JOIN filemgr.FeedDomain fd
    ON pt.DomainId = fd.DomainId

-- File format
LEFT JOIN filemgr.FileFormat ff
    ON f.ExpectedFileFormatId = ff.FileFormatId

-- File location — root path (source folder)
LEFT JOIN filemgr.FileLocation fl
    ON f.FileLocationId = fl.FileLocationId

-- Storage route — inbound/outbound containers + folders
LEFT JOIN filemgr.StorageRoute sr
    ON fl.StorageRouteId = sr.StorageRouteId

-- Inbound container (ingestion-source)
LEFT JOIN filemgr.StorageContainer sc_in
    ON sr.InboundStorageContainerId = sc_in.StorageContainerId

-- Outbound container (ingestion-landing) + Snowflake stage
LEFT JOIN filemgr.StorageContainer sc_out
    ON sr.OutboundStorageContainerId = sc_out.StorageContainerId

-- Storage endpoint (Azure storage account)
LEFT JOIN filemgr.StorageEndpoint se
    ON sc_out.StorageEndpointId = se.StorageEndpointId

-- Pre-Close feed extension — deal attributes
LEFT JOIN filemgr.PreCloseFeed pcf
    ON f.FeedId = pcf.PreCloseFeedId

-- Feed processor — file pattern + config
LEFT JOIN filemgr.FeedProcessor fpr
    ON f.FeedId = fpr.FeedId
    AND fpr.ParentFeedProcessorId IS NULL   -- root processor only

-- Feed processor execution — current execution instance
LEFT JOIN filemgr.FeedProcessorExecution fpe
    ON sf.SourceFileId = fpe.SourceFileId
    AND fpe.FeedProcessorId = fpr.FeedProcessorId
    AND fpe.ParentFeedProcessorExecutionId IS NULL  -- root execution only

-- Execution status
LEFT JOIN filemgr.FeedProcessorExecutionStatus fpes
    ON fpe.ExecutionStatusId = fpes.FeedProcessorExecutionStatusId

-- Destination file
LEFT JOIN filemgr.DestinationFile df
    ON fpe.FeedProcessorExecutionId = df.FeedProcessorExecutionId

-- Filter: only files ready for Informatica
-- Uncomment for production:
-- WHERE sfs.Code = 'ReadyForListener'

GO


