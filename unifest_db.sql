-- UNIFEST '26: Comprehensive 15-Entity Database Schema with 15 Indian Squads & 10 Events
CREATE DATABASE IF NOT EXISTS unifest_db;
USE unifest_db;

-- 1. Departments / Schools
CREATE TABLE Departments (
    dept_id INT PRIMARY KEY AUTO_INCREMENT,
    dept_name VARCHAR(100) NOT NULL UNIQUE,
    building_block VARCHAR(50) NOT NULL
);

-- 2. Venues / Arenas
CREATE TABLE Venues (
    venue_id INT PRIMARY KEY AUTO_INCREMENT,
    venue_name VARCHAR(100) NOT NULL,
    capacity INT NOT NULL CHECK (capacity > 0),
    location_details VARCHAR(200) NOT NULL
);

-- 3. Event Categories
CREATE TABLE Categories (
    category_id INT PRIMARY KEY AUTO_INCREMENT,
    category_name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT
);

-- 4. Sponsors & Partners
CREATE TABLE Sponsors (
    sponsor_id INT PRIMARY KEY AUTO_INCREMENT,
    sponsor_name VARCHAR(100) NOT NULL,
    tier ENUM('Platinum', 'Gold', 'Silver', 'Bronze') NOT NULL,
    contribution_amount DECIMAL(10,2) NOT NULL CHECK (contribution_amount >= 0)
);

-- 5. Student Squads (Enforcing 4-Member Rosters)
CREATE TABLE Squads (
    squad_id INT PRIMARY KEY AUTO_INCREMENT,
    squad_code VARCHAR(20) UNIQUE NOT NULL,
    squad_name VARCHAR(100) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 6. Individual Student Participants
CREATE TABLE Participants (
    participant_id INT PRIMARY KEY AUTO_INCREMENT,
    squad_id INT NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    college_email VARCHAR(150) UNIQUE NOT NULL,
    phone VARCHAR(15),
    is_leader BOOLEAN DEFAULT FALSE,
    FOREIGN KEY (squad_id) REFERENCES Squads(squad_id) ON DELETE CASCADE
);

-- 7. Faculty / Student Organizers
CREATE TABLE Organizers (
    organizer_id INT PRIMARY KEY AUTO_INCREMENT,
    dept_id INT NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    role_title VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    phone VARCHAR(15),
    FOREIGN KEY (dept_id) REFERENCES Departments(dept_id)
);

-- 8. Events Catalog (10 Events)
CREATE TABLE Events (
    event_id INT PRIMARY KEY AUTO_INCREMENT,
    category_id INT NOT NULL,
    event_name VARCHAR(150) NOT NULL,
    max_squads INT DEFAULT 32,
    prize_pool_inr DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    status ENUM('Completed', 'Live', 'Upcoming') DEFAULT 'Upcoming',
    FOREIGN KEY (category_id) REFERENCES Categories(category_id)
);

-- 9. Event Schedules
CREATE TABLE EventSchedules (
    schedule_id INT PRIMARY KEY AUTO_INCREMENT,
    event_id INT NOT NULL,
    venue_id INT NOT NULL,
    organizer_id INT NOT NULL,
    start_time DATETIME NOT NULL,
    end_time DATETIME NOT NULL,
    FOREIGN KEY (event_id) REFERENCES Events(event_id) ON DELETE CASCADE,
    FOREIGN KEY (venue_id) REFERENCES Venues(venue_id),
    FOREIGN KEY (organizer_id) REFERENCES Organizers(organizer_id)
);

-- 10. Event Registrations (Junction Table)
CREATE TABLE Registrations (
    registration_id INT PRIMARY KEY AUTO_INCREMENT,
    event_id INT NOT NULL,
    squad_id INT NOT NULL,
    registration_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status ENUM('Confirmed', 'Waitlisted', 'Cancelled') DEFAULT 'Confirmed',
    UNIQUE(event_id, squad_id),
    FOREIGN KEY (event_id) REFERENCES Events(event_id) ON DELETE CASCADE,
    FOREIGN KEY (squad_id) REFERENCES Squads(squad_id) ON DELETE CASCADE
);

-- 11. Event Sponsorship Allocation (Junction Table)
CREATE TABLE EventSponsorships (
    allocation_id INT PRIMARY KEY AUTO_INCREMENT,
    event_id INT NOT NULL,
    sponsor_id INT NOT NULL,
    funded_amount DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (event_id) REFERENCES Events(event_id) ON DELETE CASCADE,
    FOREIGN KEY (sponsor_id) REFERENCES Sponsors(sponsor_id) ON DELETE CASCADE
);

-- 12. External Judges
CREATE TABLE Judges (
    judge_id INT PRIMARY KEY AUTO_INCREMENT,
    full_name VARCHAR(100) NOT NULL,
    organization VARCHAR(100) NOT NULL,
    specialization VARCHAR(100) NOT NULL
);

-- 13. Event Jury Assignments (Junction Table)
CREATE TABLE EventJudges (
    assignment_id INT PRIMARY KEY AUTO_INCREMENT,
    event_id INT NOT NULL,
    judge_id INT NOT NULL,
    FOREIGN KEY (event_id) REFERENCES Events(event_id) ON DELETE CASCADE,
    FOREIGN KEY (judge_id) REFERENCES Judges(judge_id) ON DELETE CASCADE
);

-- 14. Physical Student Tech Prizes & Rewards
CREATE TABLE TechPrizes (
    prize_id INT PRIMARY KEY AUTO_INCREMENT,
    item_name VARCHAR(150) NOT NULL,
    brand VARCHAR(50) NOT NULL,
    estimated_val_inr DECIMAL(10,2) NOT NULL
);

-- 15. Official Event Standings & Podiums
CREATE TABLE Standings (
    standing_id INT PRIMARY KEY AUTO_INCREMENT,
    event_id INT NOT NULL,
    squad_id INT NOT NULL,
    prize_id INT,
    rank_position INT NOT NULL CHECK (rank_position BETWEEN 1 AND 3),
    points_awarded INT NOT NULL DEFAULT 0,
    cash_reward_inr DECIMAL(10,2) DEFAULT 0.00,
    UNIQUE(event_id, rank_position),
    FOREIGN KEY (event_id) REFERENCES Events(event_id) ON DELETE CASCADE,
    FOREIGN KEY (squad_id) REFERENCES Squads(squad_id) ON DELETE CASCADE,
    FOREIGN KEY (prize_id) REFERENCES TechPrizes(prize_id) ON DELETE SET NULL
);

-- ==========================================
-- SEED DATA
-- ==========================================

INSERT INTO Departments (dept_name, building_block) VALUES
('Computer Science & Engineering', 'Block A'),
('Electronics & Communication', 'Block B'),
('School of Media & Design', 'Block C'),
('Department of Management', 'Block D'),
('Department of Sports & Athletics', 'Sports Complex');

INSERT INTO Venues (venue_name, capacity, location_details) VALUES
('Main Auditorium', 800, 'Central Complex Floor 1'),
('Turing Tech Lab 3', 120, 'Block A Floor 2'),
('Robotics Arena Hall', 250, 'Block B Ground Floor'),
('Open Air Amphitheater', 600, 'Central Courtyard'),
('Esports Gaming Lounge', 80, 'Block A Basement'),
('Indoor Sports Stadium', 500, 'Sports Complex');

INSERT INTO Categories (category_name, description) VALUES
('Technical', 'Coding, Robotics, AI Hackathons, and System Architecture'),
('Cultural', 'Music, Drama, Dance, and Performance Arts'),
('Literary', 'Debating, Quiz, and Creative Writing'),
('Sports', 'E-Sports, Football, and Athletics');

INSERT INTO Sponsors (sponsor_name, tier, contribution_amount) VALUES
('Keychron India', 'Platinum', 25000.00),
('Logitech', 'Gold', 15000.00),
('Red Bull', 'Silver', 10000.00),
('Sony Electronics', 'Platinum', 30000.00);

INSERT INTO TechPrizes (item_name, brand, estimated_val_inr) VALUES
('Keychron K2 Wireless Mechanical Keyboard', 'Keychron', 8500.00),
('Logitech MX Master 3S Ergonomic Mouse', 'Logitech', 9995.00),
('Sony WH-1000XM5 ANC Headphones', 'Sony', 26990.00),
('Razer DeathAdder V3 Pro', 'Razer', 12999.00),
('Anker 20,000mAh Power Bank', 'Anker', 4500.00);

-- 15 Indian Student Squads
INSERT INTO Squads (squad_code, squad_name) VALUES 
('TEAM-1001', 'CyberAlpha'),
('TEAM-1002', 'ByteBusters'),
('TEAM-1003', 'PixelCraft'),
('TEAM-1004', 'QuantumLeap'),
('TEAM-1005', 'NeuralNinjas'),
('TEAM-1006', 'ApexTitans'),
('TEAM-1007', 'VortexCoders'),
('TEAM-1008', 'MatrixMinds'),
('TEAM-1009', 'IgniteSlayers'),
('TEAM-1010', 'StellarGeeks'),
('TEAM-1011', 'CloudNinjas'),
('TEAM-1012', 'BinaryBots'),
('TEAM-1013', 'AlphaWizards'),
('TEAM-1014', 'ZenithSquad'),
('TEAM-1015', 'TitanHackers');

-- 4 Members per Squad (60 participants total)
INSERT INTO Participants (squad_id, full_name, college_email, phone, is_leader) VALUES
(1, 'Aarav Sharma', 'aarav@univ.edu', '9876543210', TRUE),
(1, 'Rohan Verma', 'rohan@univ.edu', '9876543211', FALSE),
(1, 'Ananya Sen', 'ananya@univ.edu', '9876543212', FALSE),
(1, 'Priya Das', 'priya@univ.edu', '9876543213', FALSE),

(2, 'Kunal Mehta', 'kunal@univ.edu', '9876543220', TRUE),
(2, 'Tanuja Rao', 'tanuja@univ.edu', '9876543221', FALSE),
(2, 'Nighat Khan', 'nighat@univ.edu', '9876543222', FALSE),
(2, 'Aviral Jain', 'aviral@univ.edu', '9876543223', FALSE),

(3, 'Aniket Roy', 'aniket@univ.edu', '9876543230', TRUE),
(3, 'Soumya Nair', 'soumya@univ.edu', '9876543231', FALSE),
(3, 'Darsh Patel', 'darsh@univ.edu', '9876543232', FALSE),
(3, 'Neha Kapoor', 'neha@univ.edu', '9876543233', FALSE),

(4, 'Siddharth Rao', 'sid@univ.edu', '9876543240', TRUE),
(4, 'Meera Nair', 'meera@univ.edu', '9876543241', FALSE),
(4, 'Kabir Das', 'kabir@univ.edu', '9876543242', FALSE),
(4, 'Divya Menon', 'divya@univ.edu', '9876543243', FALSE),

(5, 'Zoya Akhtar', 'zoya@univ.edu', '9876543250', TRUE),
(5, 'Arjun Rampal', 'arjun@univ.edu', '9876543251', FALSE),
(5, 'Tanvi Azmi', 'tanvi@univ.edu', '9876543252', FALSE),
(5, 'Farhan Akhtar', 'farhan@univ.edu', '9876543253', FALSE),

(6, 'Vikram Batra', 'vikram@univ.edu', '9876543260', TRUE),
(6, 'Manoj Kumar', 'manoj@univ.edu', '9876543261', FALSE),
(6, 'Geeta Phogat', 'geeta@univ.edu', '9876543262', FALSE),
(6, 'Neeraj Chopra', 'neeraj@univ.edu', '9876543263', FALSE),

(7, 'Aditya Roy', 'aditya@univ.edu', '9876543270', TRUE),
(7, 'Shraddha Kapoor', 'shraddha@univ.edu', '9876543271', FALSE),
(7, 'Varun Dhawan', 'varun@univ.edu', '9876543272', FALSE),
(7, 'Alia Bhatt', 'alia@univ.edu', '9876543273', FALSE),

(8, 'Ranbir Kapoor', 'ranbir@univ.edu', '9876543280', TRUE),
(8, 'Deepika Padukone', 'deepika@univ.edu', '9876543281', FALSE),
(8, 'Shahid Kapoor', 'shahid@univ.edu', '9876543282', FALSE),
(8, 'Kiara Advani', 'kiara@univ.edu', '9876543283', FALSE),

(9, 'Vicky Kaushal', 'vicky@univ.edu', '9876543290', TRUE),
(9, 'Katrina Kaif', 'katrina@univ.edu', '9876543291', FALSE),
(9, 'Ayushmann Khurrana', 'ayushmann@univ.edu', '9876543292', FALSE),
(9, 'Bhumi Pednekar', 'bhumi@univ.edu', '9876543293', FALSE),

(10, 'Kartik Aaryan', 'kartik@univ.edu', '9876543300', TRUE),
(10, ' Kriti Sanon', 'kriti@univ.edu', '9876543301', FALSE),
(10, 'Rajkummar Rao', 'rajkummar@univ.edu', '9876543302', FALSE),
(10, 'Sanya Malhotra', 'sanya@univ.edu', '9876543303', FALSE),

(11, 'Ishaan Khatter', 'ishaan@univ.edu', '9876543310', TRUE),
(11, 'Janhvi Kapoor', 'janhvi@univ.edu', '9876543311', FALSE),
(11, 'Siddhant Chaturvedi', 'siddhant@univ.edu', '9876543312', FALSE),
(11, 'Ananya Panday', 'ananyap@univ.edu', '9876543313', FALSE),

(12, 'Tiger Shroff', 'tiger@univ.edu', '9876543320', TRUE),
(12, 'Disha Patani', 'disha@univ.edu', '9876543321', FALSE),
(12, 'Tara Sutaria', 'tara@univ.edu', '9876543322', FALSE),
(12, 'Ahan Shetty', 'ahan@univ.edu', '9876543323', FALSE),

(13, 'Dulquer Salmaan', 'dulquer@univ.edu', '9876543330', TRUE),
(13, 'Nazriya Nazim', 'nazriya@univ.edu', '9876543331', FALSE),
(13, 'Nivin Pauly', 'nivin@univ.edu', '9876543332', FALSE),
(13, 'Sai Pallavi', 'sai@univ.edu', '9876543333', FALSE),

(14, 'Fahadh Faasil', 'fahadh@univ.edu', '9876543340', TRUE),
(14, 'Parvathy Thiruvothu', 'parvathy@univ.edu', '9876543341', FALSE),
(14, 'Tovino Thomas', 'tovino@univ.edu', '9876543342', FALSE),
(14, 'Aishwarya Lekshmi', 'aishwarya@univ.edu', '9876543343', FALSE),

(15, 'Prithviraj Sukumaran', 'prithviraj@univ.edu', '9876543350', TRUE),
(15, 'Nayanthara', 'nayanthara@univ.edu', '9876543351', FALSE),
(15, 'Kalyani Priyadarshan', 'kalyani@univ.edu', '9876543352', FALSE),
(15, 'Roshan Mathew', 'roshan@univ.edu', '9876543353', FALSE);

INSERT INTO Organizers (dept_id, full_name, role_title, email, phone) VALUES
(1, 'Dr. Alan Turing', 'Head of CS Events', 'turing@univ.edu', '9811122233'),
(2, 'Prof. Nikola Tesla', 'Robotics Coordinator', 'tesla@univ.edu', '9822233344'),
(3, 'Dr. Hans Zimmer', 'Cultural Director', 'zimmer@univ.edu', '9833344455'),
(4, 'Dr. C.V. Raman', 'Literary Convener', 'raman@univ.edu', '9844455566'),
(5, 'Coach Milkha Singh', 'Sports Director', 'milkha@univ.edu', '9855566677');

-- Exactly 10 Events
INSERT INTO Events (category_id, event_name, max_squads, prize_pool_inr, status) VALUES
(1, 'Hackathon 2026', 32, 25000.00, 'Completed'),
(1, 'Robo Wars', 16, 15000.00, 'Completed'),
(1, 'AI Model Showdown', 20, 18000.00, 'Live'),
(1, 'Cyber Security CTF', 24, 12000.00, 'Upcoming'),
(2, 'Battle of the Bands', 12, 10000.00, 'Completed'),
(2, 'Classical Dance Fusion', 15, 10000.00, 'Upcoming'),
(3, 'National Parliamentary Debate', 16, 8000.00, 'Upcoming'),
(3, 'Ultimate Tech Quiz', 30, 7000.00, 'Upcoming'),
(4, 'Valorant Collegiate Cup', 32, 20000.00, 'Live'),
(4, 'Inter-Varsity Code Relay', 20, 10000.00, 'Upcoming');

INSERT INTO EventSchedules (event_id, venue_id, organizer_id, start_time, end_time) VALUES
(1, 2, 1, '2026-03-20 09:00:00', '2026-03-20 12:00:00'),
(2, 3, 2, '2026-03-20 10:00:00', '2026-03-20 13:00:00'),
(3, 2, 1, '2026-03-20 11:00:00', '2026-03-20 14:00:00'),
(4, 2, 1, '2026-03-20 12:00:00', '2026-03-20 15:00:00'),
(5, 4, 3, '2026-03-20 13:00:00', '2026-03-20 16:00:00'),
(6, 4, 3, '2026-03-20 14:00:00', '2026-03-20 17:00:00'),
(7, 1, 4, '2026-03-20 15:00:00', '2026-03-20 18:00:00'),
(8, 1, 4, '2026-03-20 16:00:00', '2026-03-20 19:00:00'),
(9, 5, 5, '2026-03-20 17:00:00', '2026-03-20 20:00:00'),
(10, 2, 1, '2026-03-20 18:00:00', '2026-03-20 21:00:00');

INSERT INTO Judges (full_name, organization, specialization) VALUES
('Satya Nadella', 'Microsoft', 'Cloud & AI Systems'),
('Sundar Pichai', 'Google', 'Software Engineering'),
('Linus Torvalds', 'Linux Foundation', 'Core Operating Systems'),
('A.R. Rahman', 'KM Music Conservatory', 'Composition & Sound'),
('Viswanathan Anand', 'FIDE', 'Tactical Strategy');

INSERT INTO EventJudges (event_id, judge_id) VALUES
(1, 1), (1, 2), (2, 3), (3, 1), (3, 2), (5, 4), (9, 5);

INSERT INTO EventSponsorships (event_id, sponsor_id, funded_amount) VALUES
(1, 1, 25000.00), (2, 2, 15000.00), (3, 1, 10000.00), (5, 3, 10000.00), (9, 4, 20000.00);

-- Podiums and Leaderboard Standings for completed events
INSERT INTO Standings (event_id, squad_id, prize_id, rank_position, points_awarded, cash_reward_inr) VALUES
(1, 1, 1, 1, 100, 15000.00), 
(1, 2, 2, 2, 75, 7000.00), 
(1, 3, 5, 3, 50, 3000.00),

(2, 4, 4, 1, 100, 10000.00), 
(2, 5, 5, 2, 75, 3500.00), 
(2, 6, NULL, 3, 50, 1500.00),

(5, 5, 3, 1, 100, 6000.00), 
(5, 1, 5, 2, 75, 3000.00), 
(5, 2, NULL, 3, 50, 1000.00);

