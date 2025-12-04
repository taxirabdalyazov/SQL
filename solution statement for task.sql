--1.Number of movies in each category (descending)
select c.name as category, count(*)as total_number_of_movie from film_category ct
join public.film f on ct.film_id=f.film_id
join public.category c on ct.category_id=c.category_id
group by c.name
order by total_number_of_movie desc

--with CTE and window function 
WITH film_counts AS (
    SELECT
        c.category_id,
        c.name AS category,
        COUNT(fc.film_id) OVER (PARTITION BY c.category_id) AS total_num_movies
    FROM category c
    JOIN film_category fc ON c.category_id = fc.category_id
),
Rank_of_movies As(
SELECT DISTINCT
    category,
    total_num_movies,
    RANK() OVER (ORDER BY total_num_movies DESC) AS rank_popularity
FROM film_counts
ORDER BY total_num_movies DESC)
select DISTINCT category, total_num_movies from Rank_of_movies
order by total_num_movies DESC


--2.Top 10 actors whose movies were rented the most
select 
	a.actor_id,
    a.first_name,
    a.last_name,
	count(*) as rate_count
from public.actor a
join public.film_actor fa using(actor_id)
join public.inventory i using (film_id)
join public.rental r using (inventory_id)
group by a.actor_id,
    	 a.first_name,
    	 a.last_name
order by rate_count desc
limit 10

--with cte and window function
with movies_rented_the_most as(
select 
	a.actor_id,
    a.first_name,
    a.last_name,
	count(*) as rate_count
from public.actor a
join public.film_actor fa using(actor_id)
join public.inventory i using (film_id)
join public.rental r using (inventory_id)
group by a.actor_id,a.first_name, a.last_name
),
Ranked as (
select actor_id,
    first_name,
    last_name,
	rate_count, 
	rank() over (order by rate_count desc) as rnk
from movies_rented_the_most
)
Select actor_id,
    first_name,
    last_name,
	rate_count
from Ranked
where rnk<=10


--3 Category on which the most money was spent
select c.name,
	   sum(p.amount) as total_amount 
from public.payment p
join public.rental r using(rental_id)
join public.inventory i using (inventory_id)
join public.film_category fc using (film_id)
join public.category c using (category_id)
group by c.category_id, c.name
order by total_amount desc
limit 1
--with cte and window function
with most_money_spnet_Category as (
select c.name,
	   sum(p.amount) as total_amount 
from public.payment p
join public.rental r using(rental_id)
join public.inventory i using (inventory_id)
join public.film_category fc using (film_id)
join public.category c using (category_id)
group by c.category_id, c.name
order by total_amount desc
), 
rank_most_money_spnet_Category as
(
select name, 
	   total_amount, 
	   RANK() OVER (ORDER BY total_amount DESC) AS rnk
from most_money_spnet_Category
)
select name, 
	   total_amount
from rank_most_money_spent_Category
where rnk<2


--4. Movies that are not in the inventory
select f.film_id,
       f.title 
from film f
left join public.inventory i using (film_id)
where i.inventory_id is null


--using not exists

select f.film_id,
       f.title 
from film f
where not exists (select 1 from inventory i where i.film_id=f.film_id)


--5 Top 3 actors with the most movies in “Children” category
with Top3_actors_in_Children_category as (
select a.actor_id,
	   a.first_name,
	   a.last_name,
	   COUNT(DISTINCT fa.film_id) AS film_count 
from actor a 
join public.film_actor fa  using (actor_id)
join public.film_category fc using (film_id)
join public.category c using (category_id)
where c.name='Children'
group by a.actor_id,a.first_name,a.last_name
),
rnk_Top3_actors_in_Children_category as (
select actor_id,
	   first_name,
	   last_name,
	   film_count,
	   RANK() over (order by film_count desc) as rnk_film_count
from Top3_actors_in_Children_category
)
select actor_id,
	   first_name,
	   last_name,
	   film_count
from rnk_Top3_actors_in_Children_category
where rnk_film_count <= 3
order by first_name, last_name

--6. cities with the number of active and inactive customers
--Using Subquery
select city, 
	   sum(active_cust) as total_active_cust,
	   sum(inactive_cust) as total_inactive_cust
from(
select cy.city,
        case when cu.active = 1 then 1 else 0 end as active_cust,
        case when cu.active = 0 then 1 else 0 end as inactive_cust
    from city cy
    join address a USING (city_id)
    join customer cu USING (address_id)
)e
group by city
order by total_inactive_cust desc
--general from 
select cy.city,
		sum(case when co.active=1 then 1 else 0 end) as active_cust,
		sum(case when co.active=0 then 1 else 0 end) as inactive_cust
from public.city cy
join public.address a using (city_id)
join public.customer co using (address_id)
group by cy.city_id, cy.city
order by inactive_cust desc


--7.The category with the highest total rental hours
with category_city_hours as(
select cy.city,
	   c.name as category,
       ROUND(sum(	
	   EXTRACT(EPOCH FROM (r.return_date - r.rental_date)) / 3600.0
	   ),3) as total_hours
	   from  city cy
join public.address a using (city_id)
join public.customer cu using (address_id)
join public.rental r using(customer_id)
join public.inventory i using(inventory_id)
join public.film_category fc using (film_id)
join public.category c using(category_id)
where (cy.city like 'A%' or cy.city like '%-%') and r.return_date is not null
group by cy.city, c.category_id,c.name 	   
),
rnk_category_city_hours as (
select city,
	   category,
	   total_hours,
	   rank() over (partition by city order by total_hours desc) as rnk
from category_city_hours)
select city,
	   category,
	   total_hours
from rnk_category_city_hours
where rnk=1
order by city, category
	