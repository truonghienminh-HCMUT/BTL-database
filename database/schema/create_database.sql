-- Chạy qua run_1a.sql hoặc run_all.sql. Hai file đó khai báo DatabaseName.
USE master;
GO

SET IMPLICIT_TRANSACTIONS OFF;
IF @@TRANCOUNT <> 0
    THROW 51000, N'Hãy chạy script tạo CSDL trong cửa sổ mới không có giao dịch đang mở.', 1;

IF DB_ID(N'$(DatabaseName)') IS NOT NULL
    THROW 51001, N'Tên CSDL đã tồn tại. Chọn tên mới trong DatabaseName để dựng lại từ đầu.', 1;
GO

CREATE DATABASE [$(DatabaseName)];
GO

USE [$(DatabaseName)];
GO
