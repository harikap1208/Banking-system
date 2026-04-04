CREATE TABLE accounts (
    account_id INT PRIMARY KEY,
    name VARCHAR(100),
    balance DECIMAL(10,2) DEFAULT 0
);

CREATE TABLE transactions (
    txn_id INT PRIMARY KEY AUTO_INCREMENT,
    account_id INT,
    amount DECIMAL(10,2),
    txn_type ENUM('Deposit','Withdraw'),
    txn_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (account_id) REFERENCES accounts(account_id)
);

CREATE TABLE logs (
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    message VARCHAR(255),
    log_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);



DELIMITER $$

CREATE TRIGGER trg_log_transaction
AFTER INSERT ON transactions
FOR EACH ROW
BEGIN
    DECLARE msg VARCHAR(255);

    IF NEW.txn_type = 'Deposit' THEN
        SET msg = CONCAT('Transaction of ', NEW.amount, 
                         ' deposited for Account ', NEW.account_id);
    ELSE
        SET msg = CONCAT('Transaction of ', NEW.amount, 
                         ' withdrawn for Account ', NEW.account_id);
    END IF;

    INSERT INTO logs(message, log_time)
    VALUES(msg, NOW());
END$$

DELIMITER ;


DELIMITER $$

CREATE TRIGGER trg_update_balance
AFTER INSERT ON transactions
FOR EACH ROW
BEGIN
    IF NEW.txn_type = 'Deposit' THEN
        UPDATE accounts
        SET balance = balance + NEW.amount
        WHERE account_id = NEW.account_id;

    ELSEIF NEW.txn_type = 'Withdraw' THEN
        UPDATE accounts
        SET balance = balance - NEW.amount
        WHERE account_id = NEW.account_id;
    END IF;
END$$

DELIMITER ;


LOCK TABLES accounts WRITE;
UPDATE accounts
SET balance = balance + 500
WHERE account_id = 101;
UNLOCK TABLES;


DELIMITER $$

CREATE TRIGGER trg_validate_withdrawal
BEFORE INSERT ON transactions
FOR EACH ROW
BEGIN
    DECLARE current_balance DECIMAL(10,2);

    IF NEW.txn_type = 'Withdraw' THEN

        SELECT balance INTO current_balance
        FROM accounts
        WHERE account_id = NEW.account_id;

        IF current_balance < NEW.amount THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient Balance!';
        END IF;

    END IF;
END$$

DELIMITER ;


mysql> insert into accounts values(103,'Anjali',1000);
Query OK, 1 row affected (0.01 sec)

mysql> insert into transactions values(4,103,250,'Deposite',NOW());
Query OK, 1 row affected (0.01 sec)
mysql> select * from accounts;
+------------+--------+---------+
| account_id | name   | balance |
+------------+--------+---------+
|        101 | Deepu  | 1100.00 |
|        102 | Rahul  | 2000.00 |
|        103 | Anjali | 1000.00 |
+------------+--------+---------+
3 rows in set (0.00 sec)

mysql> select * from transactions;
+--------+------------+---------+----------+---------------------+
| txn_id | account_id | amount  | txn_type | txn_date            |
+--------+------------+---------+----------+---------------------+
|      1 |        101 |  500.00 | Deposit  | 2026-04-01 21:56:32 |
|      2 |        101 |  200.00 | Withdraw | 2026-04-01 21:56:32 |
|      3 |        102 | 1000.00 | Deposit  | 2026-04-01 21:56:32 |
|      4 |        103 |  250.00 | Deposite | 2026-04-01 22:00:44 |
+--------+------------+---------+----------+---------------------+
4 rows in set (0.00 sec)

mysql> select * from logs;
+--------+--------------------------------------------------+---------------------+
| log_id | message                                          | log_time            |
+--------+--------------------------------------------------+---------------------+
|      1 | Transaction of 250.00 withdrawn from Account 103 | 2026-04-01 22:00:44 |
+--------+--------------------------------------------------+---------------------+
1 row in set (0.00 sec)
