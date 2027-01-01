SET SERVEROUTPUT ON
DECLARE
    l_errors NUMBER := 0;
BEGIN
    FOR r IN (SELECT * FROM user_errors WHERE name LIKE 'RO\_%' ESCAPE '\' AND attribute = 'ERROR') LOOP
        DBMS_OUTPUT.PUT_LINE(r.name || ':' || r.line || ' ' || r.text);
        l_errors := l_errors + 1;
    END LOOP;
    IF l_errors > 0 THEN
        RAISE_APPLICATION_ERROR(-20999, 'Compilation failed');
    END IF;
END;
/
