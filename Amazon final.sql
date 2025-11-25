--Adding and updating columns--

alter table order_items
add column total_sales float;

select * from order_items;

update order_items
set total_sales = price_per_unit * quantity;

--top 10 selling products(with total_sales,product_id,product_name,total_orders)--
select oi.product_id,
p.product_name,
sum(oi.total_sales) as total_sales,
count(o.order_id) as  total_orders
from orders o
join order_items oi on oi.order_id = o.order_id
join products p on p.product_id = oi.product_id
group by 1,2
order by 3 desc
limit 10;

--Revenue by category--

select p.category_id,
c.category_name,
sum(oi.total_sales) as total_sales,
sum(oi.total_sales)/(select sum(total_sales) from order_items)*100 as contribution
from order_items oi
join products p on p.product_id = oi.product_id
left join category c
on c.category_id = p.category_id
group by 1,2
order by 3 desc;

--avg order value of each customer(only customers who have ordered more than 3 times)--

select c.customer_id,concat(c.first_name,' ',c.last_name) as full_name,
sum(oi.total_sales)/count(o.order_id) as AOV
from orders o
join customers c on o.customer_id = c.customer_id
join order_items oi 
on oi.order_id = o.order_id
group by 1,2
HAVING COUNT(O.ORDER_ID) > 3;

--MONTHLY SALES TREND
--DISPLAY THE SALES TREND, GROUPING BY MONTH, RETURN CURRENT MONTH SALE, LAST MONTH SALE--

select month,year,total_sales as current_month_sales,
lag(total_sales,1) over(order by year,month) as last_month_sales
from(
SELECT round(sum(total_sales :: numeric),2) as total_sales,extract(month from order_date) as month,
extract(year from order_date) as year
FROM ORDER_ITEMS OI
JOIN ORDERS O ON O.order_id =oi.order_id
group by 2,3
order by year,month) as t1; 

--BEST SELLING CATEGORY IN EACH STATE(INCLUDE THE TOTAL SALES IN EACH STATE)---

SELECT * FROM CUSTOMERS C
JOIN ORDERS O ON C.CUSTOMER_ID = O.CUSTOMER_ID
join order_items io on io.order_id = o.order_id;

WITH RANKING_TABLE AS
(
SELECT c.state,ct.category_name,sum(io.total_sales) as total_sales,
rank() over (partition by c.state order by sum(io.total_sales) desc)
FROM CUSTOMERS C
JOIN ORDERS O ON C.CUSTOMER_ID = O.CUSTOMER_ID
join order_items io on io.order_id = o.order_id
join products p on p.product_id = io.product_id
join category ct on ct.category_id = p.category_id
group by 1,2
)
SELECT * FROM RANKING_TABLE
WHERE RANK = 1;


--CUSTOMER LIFE TIME VALE(CLTV)--

SELECT * FROM
CUSTOMERS C 
JOIN ORDERS O ON O.CUSTOMER_ID = C.CUSTOMER_ID
join order_items oi on oi.order_id = o.order_id;

SELECT C.CUSTOMER_ID,CONCAT(first_name ,' ',last_name) as full_name,Sum(total_sales) AS CLTV
 FROM
CUSTOMERS C 
JOIN ORDERS O ON O.CUSTOMER_ID = C.CUSTOMER_ID
join order_items oi on oi.order_id = o.order_id
group by 1
ORDER BY 3 DESC;


--- QUERY PRODUCTS WITH STOCK LEVELS BELOW 10 UNITS--

SELECT i.inventory_id,p.product_name,i.stock as current_stock_left,
i.last_stock_date
from inventory i
join products p on 
p.product_id = i.product_id
where stock > 10;

-- payment success rate--

select p.payment_status,count(*) as total_count,
count(*) :: numeric/(select count(*) from payments):: numeric * 100
from orders o
join payments p on p.order_id = o.order_id
group by 1;


--product profit margin(with their rank)---

select p.product_id,p.product_name,sum(total_sales -(p.cogs * oi.quantity)) as profit
,sum(total_sales -(p.cogs * oi.quantity))/sum(total_sales) as profit_margin,
dense_rank() over(order by sum(total_sales -(p.cogs * oi.quantity))desc) as product_rank
from order_items as oi
join products p on p.product_id = oi.product_id
group by 1,2;

-- inactive sellers--

select * from sellers
where seller_id not in(select seller_id from orders
where order_date >= current_date - interval '6 months' );

---top 5 customers--

select c.state,
concat(c.first_name , ' ' , c.last_name) as name,
count(o.order_id) as total_orders,
sum(total_sales) as total_sale,
dense_rank () over(partition by c.state order by count(o.order_id)desc) as rank
from customers c
join orders o on o.customer_id = c.customer_id
join order_items oi
on oi.order_id = o.order_id
group by 1,2
order by total_sale desc
limit 5;

--products with decreasing revenue compared to last year--

with last_year_sales as

(select p.product_id,p.product_name,sum(oi.total_sales) as revenue
from orders o
join order_items as oi on oi.order_id = o.order_id
join products p 
on p.product_id = oi.product_id
where extract(year from o.order_date) = 2023
group by 1,2),

current_year_sale as
(select p.product_id,p.product_name,sum(oi.total_sales) as revenue
from orders o
join order_items as oi on oi.order_id = o.order_id
join products p 
on p.product_id = oi.product_id
where extract(year from o.order_date) = 2024
group by 1,2)

select cs.product_id,
ls.revenue,
cs.revenue,
ls.revenue - cs.revenue as rev_diff,
round((ls.revenue - cs.revenue) :: numeric/ls.revenue :: numeric * 100,2) as revenue_dec_ratio
from last_year_sales as ls
join current_year_sale as cs
on ls.product_id = cs.product_id
where ls.revenue > cs.revenue
order by 5 desc
limit 10;

















