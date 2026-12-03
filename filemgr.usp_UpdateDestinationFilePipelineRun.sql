CREATE OR ALTER PROCEDURE filemgr.usp_UpdateDestinationFilePipelineRun
    @DestinationFileId      INT           = NULL,  -- preferred — pass when available
    @DestinationFileNumber  BIGINT        = NULL,  -- fallback — pass from trigger subject
    @Status                 VARCHAR(20),           -- running | succeeded | failed
    @StatusMessage          VARCHAR(MAX)  = NULL,
    @FabricRunId            VARCHAR(200)  = NULL,
    @FabricPipelineUrl      VARCHAR(2000) = NULL
AS
BEGIN
    /******************************************
    Ticket       Author          Date          Description
    --------     ----------      ----------    ----------------
    CDP-490      RVuddaraju      10/23/2026    Updates pipeline execution status
                                               per destination file. One record
                                               per DestinationFileId — no duplicates.
    ******************************************/

    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

    -- Resolve DestinationFileId from DestinationFileNumber if not provided
    IF @DestinationFileId IS NULL AND @DestinationFileNumber IS NOT NULL
        SELECT @DestinationFileId = DestinationFileId
        FROM filemgr.DestinationFile
        WHERE FileNumber = @DestinationFileNumber;

    -- Exit gracefully if DestinationFileId cannot be resolved
    IF @DestinationFileId IS NULL RETURN;

    -- ========================================================================
    -- RUNNING — UPSERT pattern
    -- Guarantees ONE record per DestinationFileId
    -- If record exists (any status) → update most recent record
    -- If no record exists → insert new running record
    -- CompletedDate reset to NULL on rerun to reopen the record
    -- ========================================================================
    IF @Status = 'running'
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM filemgr.DestinationFilePipelineRun
            WHERE DestinationFileId = @DestinationFileId
        )
            -- Update most recent record — handles reprocessing without duplicates
            UPDATE filemgr.DestinationFilePipelineRun
            SET
                Status            = 'running',
                StatusMessage     = COALESCE(@StatusMessage, 'Pipeline started'),
                FabricRunId       = @FabricRunId,
                FabricPipelineUrl = @FabricPipelineUrl,
                StartedDate       = GETUTCDATE(),
                CompletedDate     = NULL  -- reset on rerun
            WHERE DestinationFilePipelineRunId = (
                SELECT MAX(DestinationFilePipelineRunId)
                FROM filemgr.DestinationFilePipelineRun
                WHERE DestinationFileId = @DestinationFileId
            );

        ELSE
            -- No record exists — insert running directly
            INSERT INTO filemgr.DestinationFilePipelineRun (
                DestinationFileId, Status, StatusMessage,
                FabricRunId, FabricPipelineUrl,
                StartedDate, CreatedDate
            )
            VALUES (
                @DestinationFileId, 'running',
                COALESCE(@StatusMessage, 'Pipeline started'),
                @FabricRunId, @FabricPipelineUrl,
                GETUTCDATE(), GETUTCDATE()
            );
    END

    -- ========================================================================
    -- SUCCEEDED / FAILED — update active running record
    -- Safety check: only updates where CompletedDate IS NULL
    -- ========================================================================
    ELSE IF @Status IN ('succeeded', 'failed')
        UPDATE filemgr.DestinationFilePipelineRun
        SET
            Status        = @Status,
            StatusMessage = @StatusMessage,
            CompletedDate = GETUTCDATE()
        WHERE DestinationFileId = @DestinationFileId
          AND Status            = 'running'
          AND CompletedDate     IS NULL;

END;
GO