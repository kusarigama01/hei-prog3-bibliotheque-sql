-- =============================================================
-- PROG3 - Base bibliotheque
-- Correction des 15 requetes SQL (PostgreSQL)
-- Base de reference : bibliotheque.sql fourni dans la conversation
-- =============================================================

-- NIVEAU 1 : UNE SEULE TABLE

-- 1. Livres de la categorie Informatique, parus apres 2000
-- Attendu : 7 lignes
SELECT titre, annee_parution
FROM livre
WHERE id_categorie = 3
  AND annee_parution > 2000
ORDER BY annee_parution ASC, titre ASC;

-- 2. Adherents dont l'e-mail commence par m, sans tenir compte de la casse
-- Attendu : 2 lignes
SELECT nom, prenom, email
FROM adherent
WHERE LOWER(email) LIKE 'm%'
ORDER BY nom, prenom;

-- 3. Emprunts effectues en octobre 2026, tries par date
-- Attendu : 15 lignes
SELECT *
FROM emprunt
WHERE date_emprunt >= DATE '2026-10-01'
  AND date_emprunt <  DATE '2026-11-01'
ORDER BY date_emprunt ASC, id_emprunt ASC;


-- NIVEAU 2 : JOINTURES

-- 4. Exemplaires en mauvais etat : code-barres, titre et categorie
-- Attendu : 9 lignes
SELECT ex.code_barre,
       l.titre,
       c.libelle AS categorie
FROM exemplaire AS ex
JOIN livre AS l
  ON l.id_livre = ex.id_livre
JOIN categorie AS c
  ON c.id_categorie = l.id_categorie
WHERE ex.etat = 'mauvais'
ORDER BY ex.code_barre;

-- 5. Livres d'Albert Camus avec leur categorie
-- Attendu : 3 lignes
SELECT l.titre,
       c.libelle AS categorie
FROM auteur AS a
JOIN ecrire AS ec
  ON ec.id_auteur = a.id_auteur
JOIN livre AS l
  ON l.id_livre = ec.id_livre
JOIN categorie AS c
  ON c.id_categorie = l.id_categorie
WHERE a.nom = 'Camus'
  AND a.prenom = 'Albert'
ORDER BY l.titre;

-- 6. Historique des emprunts de Lova Rasoanaivo
-- Attendu : 21 lignes, dont une sans date de retour
SELECT em.date_emprunt,
       l.titre,
       em.date_retour
FROM adherent AS ad
JOIN emprunt AS em
  ON em.id_adherent = ad.id_adherent
JOIN exemplaire AS ex
  ON ex.id_exemplaire = em.id_exemplaire
JOIN livre AS l
  ON l.id_livre = ex.id_livre
WHERE ad.nom = 'Rasoanaivo'
  AND ad.prenom = 'Lova'
ORDER BY em.date_emprunt DESC, em.id_emprunt DESC;

-- 7. Filleuls d'Andrianina Rakotomalala (jointure reflexive)
-- Attendu : 3 lignes
SELECT filleul.nom,
       filleul.prenom
FROM adherent AS parrain
JOIN adherent AS filleul
  ON filleul.id_parrain = parrain.id_adherent
WHERE parrain.nom = 'Rakotomalala'
  AND parrain.prenom = 'Andrianina'
ORDER BY filleul.nom, filleul.prenom;

-- 8. Livres qui n'ont jamais ete empruntes, quel que soit leur exemplaire
-- Attendu : 1 ligne
-- Important : ne pas filtrer les lignes em.id_emprunt IS NULL dans WHERE,
-- sinon on pourrait garder un livre dont un autre exemplaire a ete emprunte.
SELECT l.titre
FROM livre AS l
LEFT JOIN exemplaire AS ex
  ON ex.id_livre = l.id_livre
LEFT JOIN emprunt AS em
  ON em.id_exemplaire = ex.id_exemplaire
GROUP BY l.id_livre, l.titre
HAVING COUNT(em.id_emprunt) = 0
ORDER BY l.titre;


-- NIVEAU 3 : AGREGATION

-- 9. Auteurs ayant ecrit ou co-ecrit au moins deux livres
-- Attendu : 5 lignes
SELECT a.nom,
       a.prenom,
       COUNT(DISTINCT ec.id_livre) AS nombre_livres
FROM auteur AS a
JOIN ecrire AS ec
  ON ec.id_auteur = a.id_auteur
GROUP BY a.id_auteur, a.nom, a.prenom
HAVING COUNT(DISTINCT ec.id_livre) >= 2
ORDER BY nombre_livres DESC, a.nom, a.prenom;

-- 10. Les cinq livres les plus empruntes, tous exemplaires confondus
-- Attendu : 5 lignes ; le premier totalise 17 emprunts
SELECT l.titre,
       COUNT(em.id_emprunt) AS nombre_emprunts
FROM livre AS l
JOIN exemplaire AS ex
  ON ex.id_livre = l.id_livre
JOIN emprunt AS em
  ON em.id_exemplaire = ex.id_exemplaire
GROUP BY l.id_livre, l.titre
ORDER BY nombre_emprunts DESC, l.titre ASC
LIMIT 5;

-- 11. Pour chaque adherent ayant au moins un retour en retard,
-- le nombre d'emprunts rendus apres la date prevue
-- Attendu : 19 lignes
SELECT ad.nom,
       ad.prenom,
       COUNT(em.id_emprunt) AS retours_en_retard
FROM adherent AS ad
JOIN emprunt AS em
  ON em.id_adherent = ad.id_adherent
WHERE em.date_retour IS NOT NULL
  AND em.date_retour > em.date_retour_prevue
GROUP BY ad.id_adherent, ad.nom, ad.prenom
ORDER BY retours_en_retard DESC, ad.nom, ad.prenom;

-- 12. Nombre de filleuls de chaque parrain
-- Attendu : 4 lignes
SELECT parrain.nom,
       parrain.prenom,
       COUNT(filleul.id_adherent) AS nombre_filleuls
FROM adherent AS parrain
JOIN adherent AS filleul
  ON filleul.id_parrain = parrain.id_adherent
GROUP BY parrain.id_adherent, parrain.nom, parrain.prenom
ORDER BY nombre_filleuls DESC, parrain.nom, parrain.prenom;

-- 13. Duree moyenne des emprunts rendus, par categorie, en jours
-- Attendu : 5 lignes
SELECT c.libelle AS categorie,
       ROUND(AVG(em.date_retour - em.date_emprunt), 1) AS duree_moyenne_jours
FROM categorie AS c
JOIN livre AS l
  ON l.id_categorie = c.id_categorie
JOIN exemplaire AS ex
  ON ex.id_livre = l.id_livre
JOIN emprunt AS em
  ON em.id_exemplaire = ex.id_exemplaire
WHERE em.date_retour IS NOT NULL
GROUP BY c.id_categorie, c.libelle
ORDER BY c.libelle;


-- NIVEAU 4 : SYNTHESE

-- 14. Adherents ayant actuellement plus d'un emprunt en cours
-- Dans cette base, un emprunt en cours est identifie par date_retour IS NULL.
-- Attendu : 5 lignes
SELECT ad.nom,
       ad.prenom,
       COUNT(em.id_emprunt) AS emprunts_en_cours
FROM adherent AS ad
JOIN emprunt AS em
  ON em.id_adherent = ad.id_adherent
WHERE em.date_retour IS NULL
GROUP BY ad.id_adherent, ad.nom, ad.prenom
HAVING COUNT(em.id_emprunt) > 1
ORDER BY emprunts_en_cours DESC, ad.nom, ad.prenom;

-- 15. Pour chaque categorie : nombre de livres, d'exemplaires et d'emprunts
-- Attendu : 6 lignes ; Roman = 10 livres, 28 exemplaires, 117 emprunts
-- Les trois agregations sont calculees separement pour eviter les doublons
-- produits par les jointures entre plusieurs relations 1-N.
WITH nb_livres AS (
    SELECT id_categorie,
           COUNT(*) AS nombre_livres
    FROM livre
    GROUP BY id_categorie
),
nb_exemplaires AS (
    SELECT l.id_categorie,
           COUNT(ex.id_exemplaire) AS nombre_exemplaires
    FROM livre AS l
    LEFT JOIN exemplaire AS ex
      ON ex.id_livre = l.id_livre
    GROUP BY l.id_categorie
),
nb_emprunts AS (
    SELECT l.id_categorie,
           COUNT(em.id_emprunt) AS nombre_emprunts
    FROM livre AS l
    LEFT JOIN exemplaire AS ex
      ON ex.id_livre = l.id_livre
    LEFT JOIN emprunt AS em
      ON em.id_exemplaire = ex.id_exemplaire
    GROUP BY l.id_categorie
)
SELECT c.libelle AS categorie,
       COALESCE(nl.nombre_livres, 0) AS nombre_livres,
       COALESCE(ne.nombre_exemplaires, 0) AS nombre_exemplaires,
       COALESCE(nem.nombre_emprunts, 0) AS nombre_emprunts
FROM categorie AS c
LEFT JOIN nb_livres AS nl
  ON nl.id_categorie = c.id_categorie
LEFT JOIN nb_exemplaires AS ne
  ON ne.id_categorie = c.id_categorie
LEFT JOIN nb_emprunts AS nem
  ON nem.id_categorie = c.id_categorie
ORDER BY c.id_categorie;
