-- Palmiye Konakları site yönetimi veri tabanı (SQL Server)
-- Dosyanın tamamı tek seferde çalıştırılır. Tablolar zaten varsa hiçbir şey değiştirmeden durur.

IF DB_ID('PalmiyeKonaklar') IS NULL
    CREATE DATABASE PalmiyeKonaklar;
go
USE PalmiyeKonaklar;
go
IF OBJECT_ID('dbo.Bloklar') IS NOT NULL
BEGIN
    RAISERROR(N'PalmiyeKonaklar zaten kurulu. Yeniden kurmak için önce silin: USE master; DROP DATABASE PalmiyeKonaklar', 16, 1);
    SET NOEXEC ON; -- kalan bölümleri çalıştırma
END
go

CREATE TABLE Bloklar (
    BlokID INT PRIMARY KEY IDENTITY(1,1),
    BlokAdi NVARCHAR(10) NOT NULL 
);


CREATE TABLE Daireler (
    DaireID INT PRIMARY KEY IDENTITY(1,1), 
    BlokID INT FOREIGN KEY REFERENCES Bloklar(BlokID), 
    KatNo INT NOT NULL, 
    DaireNo INT NOT NULL, 
    OdaSayisi NVARCHAR(10) NOT NULL,
    EvSahibi NVARCHAR(100),
    Kiraci NVARCHAR(100) 
);


CREATE TABLE Personel (
    PersonelID INT PRIMARY KEY IDENTITY(1,1), 
    AdSoyad NVARCHAR(100) NOT NULL, 
    Gorev NVARCHAR(50) NOT NULL, 
    BlokID INT NULL FOREIGN KEY REFERENCES Bloklar(BlokID) 
);


CREATE TABLE BlokTemsilcileri (
    TemsilciID INT PRIMARY KEY IDENTITY(1,1), 
    BlokID INT FOREIGN KEY REFERENCES Bloklar(BlokID), 
    AdSoyad NVARCHAR(100) NOT NULL, 
    Rol NVARCHAR(10) NOT NULL 
);


CREATE TABLE ApartmanGorevlileri (
    GorevliID INT PRIMARY KEY IDENTITY(1,1), 
    AdSoyad NVARCHAR(100) NOT NULL, 
    BlokID INT FOREIGN KEY REFERENCES Bloklar(BlokID) 
);


CREATE TABLE Aidatlar (
    AidatID INT PRIMARY KEY IDENTITY(1,1), 
    DaireID INT FOREIGN KEY REFERENCES Daireler(DaireID), 
    Donem DATE NOT NULL, -- aidatın ait olduğu ayın ilk günü (Ocak 2025 = 2025-01-01)
    Tutar DECIMAL(10,2) NOT NULL, 
    OdemeDurumu BIT NOT NULL DEFAULT 0, 
    OdemeTarihi DATE NULL, 
    CONSTRAINT CK_Aidatlar_Donem CHECK (DAY(Donem) = 1), 
    CONSTRAINT UQ_Aidatlar_Daire_Donem UNIQUE (DaireID, Donem) -- bir daireye aynı ay için tek aidat
);


CREATE TABLE Giderler (
    GiderID INT PRIMARY KEY IDENTITY(1,1), 
    GiderAdi NVARCHAR(100) NOT NULL, 
    Tutar DECIMAL(10,2) NOT NULL, 
    Tarih DATE NOT NULL
);


CREATE TABLE GuvenlikVardiyalar (
    VardiyaID INT PRIMARY KEY IDENTITY(1,1), 
    PersonelID INT FOREIGN KEY REFERENCES Personel(PersonelID),
    Gun NVARCHAR(20) NOT NULL, 
    Vardiya NVARCHAR(10) NOT NULL 
);


CREATE TABLE AidatLoglari (
    LogID INT PRIMARY KEY IDENTITY(1,1), 
    AidatID INT NOT NULL FOREIGN KEY REFERENCES Aidatlar(AidatID), 
    EskiDurum BIT NOT NULL, 
    YeniDurum BIT NOT NULL, 
    OdemeTarihi DATE NULL, 
    IslemZamani DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(), 
    Kullanici NVARCHAR(128) NOT NULL DEFAULT ORIGINAL_LOGIN() 
);


go
CREATE FUNCTION ToplamAidat()
RETURNS DECIMAL(10,2)
AS
BEGIN
    DECLARE @Toplam DECIMAL(10,2);
    SELECT @Toplam = SUM(Tutar) FROM Aidatlar WHERE OdemeDurumu = 1;
    RETURN @Toplam;
END; --SELECT dbo.ToplamAidat()


go
CREATE FUNCTION BlokBazindaAidat(@BlokID INT)
RETURNS DECIMAL(10,2)
AS
BEGIN
    DECLARE @BlokToplam DECIMAL(10,2);
    SELECT @BlokToplam = SUM(A.Tutar)
    FROM Aidatlar A
    INNER JOIN Daireler D ON A.DaireID = D.DaireID
    WHERE D.BlokID = @BlokID AND A.OdemeDurumu = 1;
    RETURN @BlokToplam;
END;
--SELECT dbo.BlokBazindaAidat(1)


go
CREATE PROCEDURE OdemeYapilmayanAidatlar
    @BlokID INT = NULL 
AS
BEGIN
    SELECT 
        D.DaireNo,
        D.OdaSayisi,
        A.Donem,
        A.Tutar AS AidatTutari
    FROM Aidatlar A
    INNER JOIN Daireler D ON A.DaireID = D.DaireID
    WHERE A.OdemeDurumu = 0 
      AND (D.BlokID = @BlokID OR @BlokID IS NULL); 
END;


go
CREATE PROCEDURE AidatOde
    @AidatID INT,
    @OdemeTarihi DATE = NULL -- verilmezse bugünün tarihi yazılır
AS
BEGIN
    UPDATE Aidatlar
    SET OdemeDurumu = 1, OdemeTarihi = ISNULL(@OdemeTarihi, GETDATE())
    WHERE AidatID = @AidatID;
END;

go
CREATE TRIGGER AidatOdemeLog
ON Aidatlar
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Yeni kayıt eklenirken YeniAidatDurumu'nun yaptığı güncellemeyi loglama
    IF TRIGGER_NESTLEVEL(OBJECT_ID('dbo.YeniAidatDurumu')) > 0 RETURN;

    -- Yalnızca ödeme durumu değişen aidatları logla
    INSERT INTO AidatLoglari (AidatID, EskiDurum, YeniDurum, OdemeTarihi)
    SELECT I.AidatID, D.OdemeDurumu, I.OdemeDurumu, I.OdemeTarihi
    FROM INSERTED I
    INNER JOIN DELETED D ON I.AidatID = D.AidatID
    WHERE I.OdemeDurumu <> D.OdemeDurumu;
END;


go
CREATE TRIGGER YeniAidatDurumu
ON Aidatlar
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE Aidatlar
    SET OdemeDurumu = 0, OdemeTarihi = NULL
    WHERE AidatID IN (SELECT AidatID FROM INSERTED);
END; 

go
INSERT INTO Bloklar (BlokAdi) VALUES 
(N'B1'), (N'B2'), (N'A1'), (N'A2'), (N'A3');


INSERT INTO ApartmanGorevlileri (AdSoyad, BlokID) VALUES
(N'Ahmet Yılmaz', 1),
(N'Nuri Çelik', 2),
(N'Yusuf Demir', 3),
(N'Şükrü Kaya', 4),
(N'İzzet Ersoy', 5);


INSERT INTO Personel (AdSoyad, Gorev, BlokID) VALUES
(N'Adnan Özdemir', N'Yönetici', 5),
(N'Hakan Yıldırım', N'Yönetici Yardımcısı', 1),
(N'Can Aksoy', N'Yönetici Yardımcısı', 2),
(N'Selin Çetinkaya', N'Yönetici Yardımcısı', 3),
(N'Ece Kılıç', N'Yönetici Yardımcısı', 4),
(N'Nihat Kaya', N'Muhasebeci', NULL),
(N'Derya Öztürk', N'Mali Müşavir', NULL),
(N'Elif Demir', N'Avukat', NULL),
-- Güvenlik görevlileri (PersonelID 9-14)
(N'Hasan Çelik', N'Güvenlik', NULL),
(N'Ayşe Yılmaz', N'Güvenlik', NULL),
(N'Mehmet Kaya', N'Güvenlik', NULL),
(N'Zeynep Demir', N'Güvenlik', NULL),
(N'Ali Ersoy', N'Güvenlik', NULL),
(N'Fatma Çetin', N'Güvenlik', NULL);


INSERT INTO BlokTemsilcileri (BlokID, AdSoyad, Rol) VALUES
(1, N'Hakan Yıldırım', N'Asil'),
(1, N'Merve Gül', N'Yedek'),
(1, N'Burak Aydın', N'Yedek'),
(2, N'Can Aksoy', N'Asil'),
(2, N'Deniz Arslan', N'Yedek'),
(2, N'Cem Şahin', N'Yedek'),
(3, N'Selin Çetinkaya', N'Asil'),
(3, N'Emre Yalçın', N'Yedek'),
(3, N'Esra Topal', N'Yedek'),
(4, N'Ece Kılıç', N'Asil'),
(4, N'Onur Tekin', N'Yedek'),
(4, N'Zehra Kara', N'Yedek'),
(5, N'Adnan Özdemir', N'Asil'),
(5, N'Yasemin Çelik', N'Yedek'),
(5, N'Fatih Uslu', N'Yedek');


INSERT INTO Daireler (BlokID, KatNo, DaireNo, OdaSayisi, EvSahibi, Kiraci) VALUES
-- B1 Blok
(1, 1, 1, N'2+1', N'Zeynep Yıldız', N'Yasin Demir'),
(1, 1, 2, N'1+1', N'Mehmet Kaya', N'Merve Aydın'),
(1, 2, 1, N'4+1', N'Selin Arslan', NULL),
-- B2 Blok
(2, 3, 1, N'1+1', N'Kemal Tunç', N'Ali Güven'),
(2, 3, 2, N'2+1', N'Gül Çetin', NULL),
(2, 4, 1, N'4+1', N'Ahmet Bozkurt', N'Selma Uysal'),
-- A1 Blok
(3, 2, 1, N'3+1', N'Elif Kaya', NULL),
(3, 5, 1, N'5+1', N'Cem Karaca', N'Hande Çelik'),
-- A2 Blok
(4, 2, 1, N'3+1', N'Fatma Yılmaz', N'Veli Doğan'),
(4, 6, 1, N'5+1', N'Mustafa Özkan', NULL),
-- A3 Blok
(5, 3, 1, N'3+1', N'Sevil Güneş', N'Eren Gök'),
(5, 7, 1, N'5+1', N'Ali Çelik', N'Leyla Korkmaz');

INSERT INTO Aidatlar (DaireID, Donem, Tutar) VALUES
-- B1 Blok
(1, '2025-01-01', 2000.00),
(2, '2025-01-01', 1500.00),
(3, '2025-01-01', 2500.00),
-- B2 Blok
(4, '2025-01-01', 1500.00),
(5, '2025-01-01', 2000.00),
(6, '2025-01-01', 2500.00),
-- A1 Blok
(7, '2025-01-01', 2250.00),
(8, '2025-01-01', 2750.00),
-- A2 Blok
(9, '2025-01-01', 2250.00),
(10, '2025-01-01', 2750.00),
-- A3 Blok
(11, '2025-01-01', 2250.00),
(12, '2025-01-01', 2750.00);


INSERT INTO Giderler (GiderAdi, Tutar, Tarih) VALUES
(N'Asansör', 9000.00, '2025-01-01'),
(N'Temizlik', 8000.00, '2025-01-01'),
(N'Elektrik', 2000.00, '2025-01-01'),
(N'Su', 500.00, '2025-01-01');

INSERT INTO GuvenlikVardiyalar (PersonelID, Gun, Vardiya) VALUES
-- Hasan Çelik
(9, N'Pazartesi', N'Gündüz'),
(9, N'Salı', N'Gündüz'),
(9, N'Çarşamba', N'Gündüz'),
(9, N'Cuma', N'Gündüz'),
(9, N'Cumartesi', N'Gündüz'),
(9, N'Pazar', N'Gündüz'),
-- Ayşe Yılmaz
(10, N'Pazartesi', N'Gündüz'),
(10, N'Salı', N'Gündüz'),
(10, N'Perşembe', N'Gündüz'),
(10, N'Cuma', N'Gündüz'),
(10, N'Cumartesi', N'Gündüz'),
(10, N'Pazar', N'Gündüz'),
-- Mehmet Kaya
(11, N'Pazartesi', N'Gece'),
(11, N'Salı', N'Gece'),
(11, N'Çarşamba', N'Gece'),
(11, N'Perşembe', N'Gece'),
(11, N'Cumartesi', N'Gece'),
(11, N'Pazar', N'Gece'),
-- Zeynep Demir
(12, N'Pazartesi', N'Gece'),
(12, N'Çarşamba', N'Gece'),
(12, N'Perşembe', N'Gece'),
(12, N'Cuma', N'Gece'),
(12, N'Cumartesi', N'Gece'),
(12, N'Pazar', N'Gece'),
-- Ali Ersoy
(13, N'Pazartesi', N'Gündüz'),
(13, N'Salı', N'Gündüz'),
(13, N'Çarşamba', N'Gündüz'),
(13, N'Perşembe', N'Gündüz'),
(13, N'Cuma', N'Gündüz'),
(13, N'Pazar', N'Gündüz'),
-- Fatma Çetin
(14, N'Pazartesi', N'Gece'),
(14, N'Salı', N'Gece'),
(14, N'Çarşamba', N'Gece'),
(14, N'Perşembe', N'Gece'),
(14, N'Cuma', N'Gece'),
(14, N'Cumartesi', N'Gece');
go

SET NOEXEC OFF;
go
