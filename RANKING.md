# The Blue Report Ranking

## How Are Top Links Ranked?

The [main page](https://theblue.report) of The Blue Report displays the top links on Bluesky over the last hour, day, and week. Links are ranked by score, using the following formula:

```
score = (10 * posts) + (10 * reposts) + likes
```

Where:

* `posts` is the number of posts either containing the link, or quoting a post that contains the link (i.e. a "quote post")
* `reposts` is the number of reposts of a post that contains the link
* `likes` is the number of likes of a post that contains the link

The following rules also apply:

* Only posts marked as English are counted, along with the reposts and likes of those posts
* Only posts/reposts/likes that have occurred within the time window are counted in the score
* Only one post/repost/like is counted per user, per link
  * Example: if a user likes five separate posts containing the same link, this is counted as one like
* Likes of quote posts are not counted (the quote post itself counts as a post)
* Reposts and likes are only counted while the post is active: if a post goes 12 hours without a repost, like or quote, later ones aren't counted
* Removal of posts/reposts/likes is not counted
  * Example: if a user likes a post containing a link, then removes the like, this is still counted as one like
* Short links and other redirects are followed, so a short link and the page it leads to count as one link
* Some links are ignored, such as links to Bluesky itself, images and GIFs, non-HTTPS links, and a few sites that mostly share explicit content

The 'posts/reposts/likes' displayed under each link represents the number of each that have occurred in the past week, with the same caveats as above.

## Disclaimers

**The numbers displayed on The Blue Report should be considered an estimate.** The Blue Report is a small side project, and may contain bugs, or have brief outages/downtime where some posts/reposts/likes are missed.

Questions? Send a message to [contact@george.black](mailto:contact@george.black)!
