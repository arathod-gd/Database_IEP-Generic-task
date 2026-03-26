# Querying Data with SQL - generic task

## Overview
- SQL practice project using PostgreSQL data about continents, countries, people, and citizenship mappings.
- The repository is now a single Maven module at the root.
- Docker Compose starts only the PostgreSQL database container for local SQL work.

## Requirements
- Java 17
- Maven
- Docker and Docker Compose for the PostgreSQL container setup

## How to run
Build the project from the repository root:

```sh
mvn -q clean package
```

Start PostgreSQL from the repository root:

```sh
docker compose up -d
```

Open `psql` in the running container:

```sh
docker exec -it iep_db psql -U user -d iep_db
```

Useful commands:

```sql
\l
\dt
\q
```

## Environment
Values come from the repository root `.env` file:

- `POSTGRES_HOST=postgres`
- `POSTGRES_USER=user`
- `POSTGRES_PASSWORD=password`
- `POSTGRES_DB=iep_db`
- `POSTGRES_PORT=5432`

## Data available
- `continents` has 7 rows: Asia, Africa, Europe, North America, South America, Australia, Antarctica.
- `countries` has 6 rows: India, China, France, Germany, USA, Brazil.
- `person_countries` has 25 rows mapping people to countries.
- `people` contains sample records for multiple countries.

## Schema

Schema used:
- continents(id, name)
- countries(id, name, continent_id, population, area)
- people(id, name)
- person_countries(person_id, country_id)

## Countries

**Country with the biggest population (id and name of the country)**
```sql
SELECT id, name FROM countries ORDER BY population DESC LIMIT 1;
```
Output:
```
 id | name  
----+-------
  2 | China
(1 row)
```

**Top 10 countries with the lowest population density (names of the countries)**
```sql
SELECT name FROM countries ORDER BY (population::numeric / NULLIF(area, 0)) ASC LIMIT 10;
```
Output:
```
  name   
---------
 Brazil
 USA
 France
 China
 Germany
 India
(6 rows)
```

**Countries with population density higher than average across all countries**
```sql
SELECT name FROM countries WHERE (population::numeric / NULLIF(area, 0)) > (SELECT AVG(population::numeric / NULLIF(area, 0)) FROM countries);
```
Output:
```
  name   
---------
 India
 Germany
(2 rows)
```

**Country with the longest name (if several countries have name of the same length, show all of them)**
```sql
SELECT name FROM countries WHERE LENGTH(name) = (SELECT MAX(LENGTH(name)) FROM countries);
```
Output:
```
  name   
---------
 Germany
(1 row)
```

**All countries with name containing letter "F", sorted in alphabetical order**
```sql
SELECT name FROM countries WHERE name ILIKE '%f%' ORDER BY name ASC;
```
Output:
```
  name  
--------
 France
(1 row)
```

**Country which has a population, closest to the average population of all countries**
```sql
SELECT id, name FROM countries ORDER BY ABS(population - (SELECT AVG(population) FROM countries)) LIMIT 1;
```
Output:
```
 id | name 
----+------
  5 | USA
(1 row)
```

## Countries and Continents

**Count of countries for each continent**
```sql
SELECT c.name AS continent, COUNT(co.id) AS country_count FROM continents c LEFT JOIN countries co ON co.continent_id = c.id GROUP BY c.id, c.name ORDER BY c.name;
```
Output:
```
   continent   | country_count 
---------------+---------------
 Africa        |             0
 Antarctica    |             0
 Asia          |             2
 Australia     |             0
 Europe        |             2
 North America |             1
 South America |             1
(7 rows)
```

**Total area for each continent (print continent name and total area), sorted by area from biggest to smallest**
```sql
SELECT c.name AS continent, SUM(co.area) AS total_area FROM continents c LEFT JOIN countries co ON co.continent_id = c.id GROUP BY c.id, c.name ORDER BY total_area DESC NULLS LAST;
```
Output:
```
   continent   | total_area 
---------------+------------
 Asia          |   12884224
 North America |    9833517
 South America |    8515767
 Europe        |     908717
 Africa        |           
 Australia     |           
 Antarctica    |           
(7 rows)
```

**Average population density per continent**
```sql
SELECT c.name AS continent, AVG(co.population::numeric / NULLIF(co.area, 0)) AS avg_density FROM continents c LEFT JOIN countries co ON co.continent_id = c.id GROUP BY c.id, c.name ORDER BY c.name;
```
Output:
```
   continent   |    avg_density     
---------------+--------------------
 Africa        |                   
 Antarctica    |                   
 Asia          |  287.9668576956046
 Australia     |                   
 Europe        |   176.961292269444
 North America | 33.660388241561996
 South America |  24.89499771423995
(7 rows)
```

**For each continent, find a country with the smallest area (print continent name, country name and area)**
```sql
SELECT continent, country, area FROM (SELECT c.name AS continent, co.name AS country, co.area, ROW_NUMBER() OVER (PARTITION BY c.id ORDER BY co.area ASC) AS rn FROM continents c JOIN countries co ON co.continent_id = c.id) t WHERE rn = 1 ORDER BY continent;
```
Output:
```
   continent   | country |  area   
---------------+---------+---------
 Asia          | India   | 3287263
 Europe        | Germany |  357022
 North America | USA     | 9833517
 South America | Brazil  | 8515767
(4 rows)
```

**Find all continents, which have average country population less than 20 million**
```sql
SELECT c.name AS continent FROM continents c JOIN countries co ON co.continent_id = c.id GROUP BY c.id, c.name HAVING AVG(co.population) < 20000000 ORDER BY c.name;
```
Output:
```
 continent 
-----------
(0 rows)
```

## People

**Person with the biggest number of citizenships**
```sql
SELECT p.id, p.name, COUNT(pc.country_id) AS citizenships FROM people p JOIN person_countries pc ON pc.person_id = p.id GROUP BY p.id, p.name ORDER BY citizenships DESC LIMIT 1;
```
Output:
```
 id |     name     | citizenships 
----+--------------+--------------
 11 | Vikram Singh |            2
(1 row)
```

**All people who have no citizenship**
```sql
SELECT p.id, p.name FROM people p LEFT JOIN person_countries pc ON pc.person_id = p.id WHERE pc.person_id IS NULL ORDER BY p.id;
```
Output:
```
 id |       name       
----+------------------
 19 | Swati Choudhary
 20 | Manoj Tiwari
 21 | John Smith
 22 | Emma Johnson
 23 | Olivia Brown
 24 | Liam Taylor
 25 | Noah Anderson
 26 | Sophia Thomas
 27 | James Jackson
 28 | Mia White
 29 | Lucas Harris
 30 | Charlotte Martin
 31 | Chen Wei
 32 | Li Wang
 33 | Zhang Wei
 34 | Liu Yang
 35 | Huang Zhao
 36 | Wu Zhou
 37 | Lin Chen
 38 | Yang Liu
 39 | Zhao Wu
 40 | Wang Li
 41 | Carlos Garcia
 42 | Maria Martinez
 43 | Jose Rodriguez
 44 | Ana Lopez
 45 | Luis Hernandez
(27 rows)
```

**Country with the least people in People table**
```sql
SELECT c.id, c.name, COUNT(pc.person_id) AS people_count FROM countries c LEFT JOIN person_countries pc ON pc.country_id = c.id GROUP BY c.id, c.name ORDER BY people_count ASC LIMIT 1;
```
Output:
```
 id |  name   | people_count 
----+---------+--------------
  4 | Germany |            0
(1 row)
```

**Continent with the most people in People table**
```sql
SELECT c.id, c.name, COUNT(DISTINCT pc.person_id) AS people_count FROM continents c JOIN countries co ON co.continent_id = c.id LEFT JOIN person_countries pc ON pc.country_id = co.id GROUP BY c.id, c.name ORDER BY people_count DESC LIMIT 1;
```
Output:
```
 id | name | people_count 
----+------+--------------
  1 | Asia |           18
(1 row)
```

**Find pairs of people with the same name - print 2 ids and the name**
```sql
SELECT p1.id AS id1, p2.id AS id2, p1.name FROM people p1 JOIN people p2 ON p1.name = p2.name AND p1.id < p2.id ORDER BY p1.name, p1.id, p2.id;
```
Output:
```
 id1 | id2 | name 
-----+-----+------
(0 rows)
```
