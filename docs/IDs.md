CTID allocation:
Range	Designation
1xx	Core infrastructure
2xx	Production services
3xx	Development
4xx	Shared infrastructure utilities
5xx	HTPC
7xx	Management services
6xx	Test
8xx	Templates=Images
9xx	Templates-Clones

The application range can be expressed as [1-6]##, matching your CTID allocation plan. The 0xx range is excluded because you won't have application CTs below 100.
Universal service subranges
Range	Service category
1000–1099	Common groups	media, lxc, shared ownership groups
1100–1199	Databases
1200–1299	Web services
1300–1399	Caching / key-value
1400–1499	Messaging / queues
1500–1599	Monitoring / metrics
1600–1699	Storage / file services
1700–1999	Reserved for future categories

Range	Purpose	Allocation
0–999	System / reserved	OS and package-managed accounts
    200–799	Application identities	UID/GID matches the application's CTID
    800–899	Image / testing reserved	No normal application allocation
    900–999	Temporary / unallocated CTs	No permanent application

www-data 33
postgres 1100
