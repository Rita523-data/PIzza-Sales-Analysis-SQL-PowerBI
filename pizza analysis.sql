-- List all unique pizza names.

Select distinct name from pizza_types;

-- Total number of orders placed

select count(*) as Total_order_placed from orders;

-- Total revenue generated (price × quantity).

select round(sum(od.quantity*pz.price),2) as total_revenue
from pizzas pz 
join order_details od 
on pz.pizza_id = od.pizza_id;


-- Show all pizza sizes and their average price

select size,
	round(avg(price),2) as Avg_price
from pizzas
group by size ;

-- Find the most expensive pizza.

select pt.name, max(pz.price) as most_expensive_pizza
from pizzas pz 
join pizza_types pt 
on pz.pizza_type_id = pt.pizza_type_id
group by pt.name
order by most_expensive_pizza desc 
limit 1 ;

-- Total quantity of each pizza sold

select pt.name,
		sum(od.quantity) as Total_quantity
from order_details od 
join pizzas pz 
on od.pizza_id = pz.pizza_id
join pizza_types pt 
on pt.pizza_type_id = pz.pizza_type_id
group by pt.name
order by Total_quantity desc;

-- Top 5 best-selling pizzas by revenue

select pt.name,round(sum(od.quantity*pz.price),2) as total_revenue
from pizzas pz 
join order_details od 
on pz.pizza_id = od.pizza_id
join pizza_types pt 
on pz.pizza_type_id = pt.pizza_type_id
group by pt.name
order by total_revenue desc 
limit 5 ; 

-- Which pizza size has the highest sales volume

select pz.size,round(sum(od.quantity*pz.price),2) as total_revenue
from pizzas pz 
join order_details od 
on pz.pizza_id = od.pizza_id
group by pz.size
order by total_revenue desc 
 ; 
 
 -- Revenue contribution % by each pizza category.
 
SELECT 
    pt.category,
    ROUND(SUM(p.price * od.quantity),2) AS category_revenue,
    ROUND(
        (SUM(p.price * od.quantity) * 100.0) / 
        (SELECT SUM(p2.price * od2.quantity) 
         FROM order_details od2 
         JOIN pizzas p2 ON od2.pizza_id = p2.pizza_id), 
    2) AS revenue_percentage
FROM order_details od
JOIN pizzas p ON od.pizza_id = p.pizza_id
JOIN pizza_types pt ON p.pizza_type_id = pt.pizza_type_id
GROUP BY pt.category
ORDER BY revenue_percentage DESC;

-- Find the average order value (AOV)

with cte as (select o.order_id , 
round(sum(od.quantity*pz.price),2) as total__order_revenue
from orders o 
join order_details od 
on o.order_id = od.order_id
join pizzas pz 
on pz.pizza_id = od.pizza_id
group by o.order_id)
select round(avg(total__order_revenue),2) as avg_order_value
from cte;

-- Monthly sales trend (revenue by month)

select month(o.order_date) as Month,
        round(sum(pz.price*od.quantity),2) as Total_revenue
from pizzas pz 
join order_details od 
on od.pizza_id = pz.pizza_id
join orders o 
on o.order_id = od.order_id
group by Month 
order by Month ;

-- Day of the week with maximum orders.

select dayname(order_date) as Day_Name,
		count(distinct order_id) as Total_orders
from orders 
group by Day_Name
order by Total_orders desc;

-- Peak order time (by hour of the day).

select hour(order_time) as order_hour,
		count(distinct order_id) as Total_orders
from orders 
group by order_hour
order by Total_orders desc;

-- Month-over-month revenue growth.

with cte as (select date_format(o.order_date,'%y-%m') as Date_month,
round(sum(pz.price*od.quantity),2) as Total_revenue
from pizzas pz 
join order_details od 
on od.pizza_id = pz.pizza_id
join orders o 
on o.order_id = od.order_id
group by Date_month ),
cte1 as ( select Date_month, Total_revenue,
lag( Total_revenue,1) over (order by Date_month) as prev_month_rev
from cte)
select Date_month, Total_revenue,prev_month_rev,
round(((Total_revenue- prev_month_rev)/ prev_month_rev)*100,2) as mom_growth_percentage
from cte1;

-- Find the first and last order dates in the dataset

select max(order_date) as Last_order_date,
		min(order_date) as First_order_date
from orders;

-- Rank pizzas by revenue within each category

with total_revenue as (select pt.category,pt.pizza_type_id,
	round(sum(od.quantity*pz.price),2) as Total_revenue
from pizzas pz 
join pizza_types pt 
on pz.pizza_type_id = pt.pizza_type_id
join order_details od 
on od.pizza_id = pz.pizza_id
group by pt.category, pt.pizza_type_id)
select category, pizza_type_id, Total_revenue,
rank() over (partition by category order by Total_revenue desc) as revenue_rank
from total_revenue
order by category,revenue_rank;

-- Find the top 3 pizzas sold in each month

with cte as (select date_format(o.order_date,"%y-%m") as Yr_mnth,
		pt.name,
		sum(od.quantity) as total_pizza_sold
from pizzas pz
join pizza_types pt 
on pz.pizza_type_id = pt.pizza_type_id
join order_details od 
on od.pizza_id = pz.pizza_id
join orders o 
on o.order_id = od.order_id
group by Yr_mnth,
		pt.name),
cte1 as (select Yr_mnth,name,
total_pizza_sold,
dense_rank() over (partition by Yr_mnth order by total_pizza_sold desc) as sold_dense_rank
from cte)
select Yr_mnth,name,
total_pizza_sold,sold_dense_rank
from cte1
where sold_dense_rank<=3
order by Yr_mnth,sold_dense_rank,name;

-- Calculate cumulative revenue over time

with cte as (select month(o.order_date) as Month,
	round(sum(od.quantity*pz.price),2) as daily_rev
from orders o 
join order_details od 
on od.order_id = o.order_id
join pizzas pz 
on od.pizza_id = pz.pizza_id 
group by Month)
select Month,daily_rev,
round(sum(daily_rev) over (order by Month),2) as cumulative_rev
from cte 
order by Month;

-- Find second best-selling pizza in each category

with cte as (select pt.category,pt.name,
round(sum(od.quantity*pz.price),2) as Total_revenue
from pizzas pz 
join pizza_types pt 
on pz.pizza_type_id = pt.pizza_type_id
join order_details od 
on od.pizza_id = pz.pizza_id 
group by pt.category,pt.name),
cte1 as (select category, name, Total_revenue,
rank() over (partition by category order by Total_revenue desc) as rnk
from cte)
select category,name,Total_revenue
from cte1
where rnk = 2;

-- Identify the least popular pizza (lowest sales)

select pt.category,pt.name,
		round(sum(od.quantity*pz.price),2) as Total_revenue
from pizzas pz 
join pizza_types pt 
on pz.pizza_type_id = pt.pizza_type_id
join order_details od 
on od.pizza_id = pz.pizza_id
group by pt.name,pt.category
order by Total_revenue
limit 1 ;

-- Which pizza generated the highest revenue in a single order?

select od.order_id,pz.pizza_id,pt.name,
		round(sum(od.quantity*pz.price),2) as Total_revenue
from pizzas pz 
join pizza_types pt 
on pz.pizza_type_id = pt.pizza_type_id
join order_details od 
on od.pizza_id = pz.pizza_id
group by od.order_id,pz.pizza_id,pt.name
order by Total_revenue desc
limit 1 ;


-- Which category should the business promote for maximum growth?

with cte as (select date_format(o.order_date,'%y-%m') as Date_month,pt.category,
round(sum(pz.price*od.quantity),2) as Total_revenue
from pizzas pz 
join order_details od 
on od.pizza_id = pz.pizza_id
join orders o 
on o.order_id = od.order_id
join pizza_types pt 
on pz.pizza_type_id = pt.pizza_type_id
group by Date_month,pt.category ),
cte1 as ( select Date_month,category,Total_revenue,
lag( Total_revenue) over (partition by category order by Date_month) as prev_month_rev
from cte)
select category,
round(avg((Total_revenue- prev_month_rev)/ prev_month_rev*100),2) as avg_growth_percentage
from cte1
where prev_month_rev is not null
group by category
order by avg_growth_percentage desc ;


