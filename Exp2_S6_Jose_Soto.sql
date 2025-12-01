-- Caso 1: Reportería de Asesorías

SELECT 
    p.id_profesional "Id Profesional",
    p.appaterno || ' ' || p.apmaterno || ', ' || p.nombre "Nombre Completo",
    banca.n_asesorias_banca "N° Asesorías Banca",
    banca.total_honorarios_banca "Total Honorarios Banca",
    retail.n_asesorias_retail "N° Asesorías Retail",
    retail.total_honorarios_retail "Total Honorarios Retail",
    (banca.n_asesorias_banca + retail.n_asesorias_retail) "Total Asesorías",
    (banca.total_honorarios_banca + retail.total_honorarios_retail) "Total Honorarios"
FROM profesional p
JOIN (
    SELECT id_profesional
    FROM asesoria a
    JOIN empresa e ON a.cod_empresa = e.cod_empresa
    WHERE e.cod_sector = 3 AND a.fin_asesoria IS NOT NULL
) versatiles_banca ON p.id_profesional = versatiles_banca.id_profesional
JOIN (
    SELECT id_profesional
    FROM asesoria a
    JOIN empresa e ON a.cod_empresa = e.cod_empresa
    WHERE e.cod_sector = 4 AND a.fin_asesoria IS NOT NULL
) versatiles_retail ON p.id_profesional = versatiles_retail.id_profesional
JOIN (
    SELECT a.id_profesional,
           COUNT(*) n_asesorias_banca,
           SUM(a.honorario) total_honorarios_banca
    FROM asesoria a
    JOIN empresa e ON a.cod_empresa = e.cod_empresa
    WHERE e.cod_sector = 3 AND a.fin_asesoria IS NOT NULL
    GROUP BY a.id_profesional
) banca ON p.id_profesional = banca.id_profesional
JOIN (
    SELECT a.id_profesional,
           COUNT(*) n_asesorias_retail,
           SUM(a.honorario) total_honorarios_retail
    FROM asesoria a
    JOIN empresa e ON a.cod_empresa = e.cod_empresa
    WHERE e.cod_sector = 4 AND a.fin_asesoria IS NOT NULL
    GROUP BY a.id_profesional
) retail ON p.id_profesional = retail.id_profesional
WHERE p.id_profesional IN (
    SELECT id_profesional FROM versatiles_banca
    INTERSECT
    SELECT id_profesional FROM versatiles_retail
)
ORDER BY p.id_profesional ASC;

-- Caso 2: Resumen de Honorarios

DROP TABLE REPORTE_MES;

CREATE TABLE REPORTE_MES (
    id_profesional NUMBER,
    nombre_completo VARCHAR2(200),
    profesion VARCHAR2(50),
    comuna VARCHAR2(50),
    num_asesorias NUMBER,
    total_honorarios NUMBER,
    promedio_honorarios NUMBER,
    min_honorarios NUMBER,
    max_honorarios NUMBER
);

INSERT INTO REPORTE_MES
SELECT 
    p.id_profesional,
    NVL(TRIM(p.appaterno || ' ' || p.apmaterno || ', ' || p.nombre), 'Sin Nombre') nombre_completo,
    pr.nombre_profesion profesion,
    c.nom_comuna comuna,
    COUNT(a.id_profesional) num_asesorias,
    ROUND(NVL(SUM(a.honorario), 0)) total_honorarios,
    ROUND(NVL(AVG(a.honorario), 0)) promedio_honorarios,
    ROUND(NVL(MIN(a.honorario), 0)) min_honorarios,
    ROUND(NVL(MAX(a.honorario), 0)) max_honorarios
FROM profesional p
JOIN profesion pr ON p.cod_profesion = pr.cod_profesion
JOIN comuna c ON p.cod_comuna = c.cod_comuna
JOIN asesoria a ON p.id_profesional = a.id_profesional
WHERE a.fin_asesoria BETWEEN ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -20) AND LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -20))
  AND a.fin_asesoria IS NOT NULL
GROUP BY p.id_profesional, p.appaterno, p.apmaterno, p.nombre, pr.nombre_profesion, c.nom_comuna
ORDER BY p.id_profesional ASC;

SELECT * FROM REPORTE_MES;

-- Caso 3: Modificación de Honorarios

SELECT 
    p.id_profesional,
    ROUND(NVL(SUM(a.honorario), 0)) total_honorarios_marzo_anio_pasado,
    p.sueldo sueldo_actual
FROM profesional p
JOIN asesoria a ON p.id_profesional = a.id_profesional
WHERE a.fin_asesoria BETWEEN ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -21) AND LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -21))
  AND a.fin_asesoria IS NOT NULL
GROUP BY p.id_profesional, p.sueldo
ORDER BY p.id_profesional;

UPDATE profesional p
SET p.sueldo = p.sueldo * 
    CASE 
        WHEN NVL((SELECT SUM(honorario) FROM asesoria a 
                  WHERE a.id_profesional = p.id_profesional
                    AND a.fin_asesoria BETWEEN ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -21) AND LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -21))), 0) >= 1000000 THEN 1.15
        ELSE 1.10
    END
WHERE EXISTS (
    SELECT 1 FROM asesoria a 
    WHERE a.id_profesional = p.id_profesional
      AND a.fin_asesoria BETWEEN ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -21) AND LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -21))
      AND a.fin_asesoria IS NOT NULL
);

COMMIT;

SELECT 
    p.id_profesional,
    ROUND(NVL(SUM(a.honorario), 0)) total_honorarios_marzo_anio_pasado,
    p.sueldo sueldo_nuevo
FROM profesional p
JOIN asesoria a ON p.id_profesional = a.id_profesional
WHERE a.fin_asesoria BETWEEN ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -21) AND LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -21))
  AND a.fin_asesoria IS NOT NULL
GROUP BY p.id_profesional, p.sueldo
ORDER BY p.id_profesional;
