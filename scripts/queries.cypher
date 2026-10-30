// 在 assignment1 图逐条执行；先确认临时ID查询返回0，才执行CREATE。

// 05-person-schema
CALL db.getVertexSchema('person');

// 06-movie-schema
CALL db.getVertexSchema('movie');

// 07-produce-schema
CALL db.getEdgeSchema('produce');

// 08-temp-check
MATCH (n) WHERE n.id=2000000001 OR n.id=2000000002 RETURN count(n) AS occupied;

// 09-create
CREATE (p:person {id:2000000001,name:'Assignment Temp Person',born:2000}), (m:movie {id:2000000002,title:'Assignment Temp Movie',tagline:'Temporary experiment',duration:100}), (p)-[:produce]->(m) RETURN p.id AS person_id,m.id AS movie_id,m.duration AS duration;

// 10-read
MATCH (p:person {id:2000000001})-[:produce]->(m:movie {id:2000000002}) RETURN p.name AS name,m.title AS title,m.duration AS duration;

// 11-update
MATCH (m:movie {id:2000000002}) SET m.duration=120 RETURN m.id AS id,m.duration AS duration;

// 12-delete
MATCH (n) WHERE n.id=2000000001 OR n.id=2000000002 DETACH DELETE n;

// 13-restored-vertices
MATCH (n) RETURN label(n) AS label,count(n) AS count;

// 14-restored-relations
MATCH ()-[r:produce]->() RETURN count(r) AS relations;

// 15-aggregation
MATCH (p:person)-[:produce]->(m:movie)
WITH DISTINCT p.id AS person_id,p.name AS person_name,m.id AS movie_id,m.duration AS duration
WITH person_id,person_name,count(movie_id) AS movie_count,avg(duration) AS avg_duration,min(duration) AS min_duration,max(duration) AS max_duration
WHERE movie_count >= 2
RETURN person_id,person_name,movie_count,avg_duration,min_duration,max_duration
ORDER BY movie_count DESC,person_id ASC;

// 16-aggregate-detail
MATCH (p:person {id:665})-[:produce]->(m:movie) RETURN DISTINCT m.id AS id,m.title AS title,m.duration AS duration ORDER BY id;

// 17-aggregation-compact
MATCH (p:person)-[:produce]->(m:movie)
WITH DISTINCT p.id AS person_id,p.name AS person_name,m.id AS movie_id,m.duration AS duration
WITH person_id,person_name,count(movie_id) AS movie_count,avg(duration) AS avg_duration,min(duration) AS min_duration,max(duration) AS max_duration
WHERE movie_count >= 2
RETURN [person_id,person_name,movie_count,avg_duration,min_duration,max_duration] AS id_name_count_avg_min_max;