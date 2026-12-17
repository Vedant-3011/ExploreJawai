<?php
/**
 * wp-admin Posts table: readable titles (fix Yoast / extra columns crushing layout).
 *
 * @package Explore_Jawai
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

/**
 * Drop wide SEO columns from the All Posts screen (meta description still editable in the post).
 *
 * @param string[] $columns Column headers.
 * @return string[]
 */
function explore_jawai_admin_posts_columns( $columns ) {
	$remove = array(
		'wpseo-score',
		'wpseo-score-readability',
		'wpseo-metadesc',
		'wpseo-title',
		'wpseo-focuskw',
		'wpseo-links',
		'wpseo-linked',
		'wpseo-links-to',
		'wpseo-links-out',
		'wpseo-nofollow',
		'wpseo-noindex',
		'seopress_title',
		'seopress_desc',
		'seopress_noindex',
		'seopress_nofollow',
		'seopress_score',
		'stats',
		'jetpack-stats-dash',
	);
	foreach ( $remove as $key ) {
		unset( $columns[ $key ] );
	}
	return $columns;
}
add_filter( 'manage_posts_columns', 'explore_jawai_admin_posts_columns', 100 );
add_filter( 'manage_pages_columns', 'explore_jawai_admin_posts_columns', 100 );
add_filter( 'manage_edit-category_columns', 'explore_jawai_admin_posts_columns', 100 );
add_filter( 'manage_edit-post_tag_columns', 'explore_jawai_admin_posts_columns', 100 );

/**
 * Admin CSS for post list table layout.
 */
function explore_jawai_admin_posts_list_assets( $hook ) {
	if ( ! in_array( $hook, array( 'edit.php', 'edit-tags.php' ), true ) ) {
		return;
	}
	wp_enqueue_style(
		'explore-jawai-admin-posts-list',
		get_stylesheet_directory_uri() . '/assets/css/admin-posts-list.css',
		array(),
		'2.5.5'
	);
}
add_action( 'admin_enqueue_scripts', 'explore_jawai_admin_posts_list_assets' );

/**
 * Default more rows on All Posts so pagination is less confusing.
 *
 * @param int    $per_page    Posts per page.
 * @param string $post_type Post type.
 * @return int
 */
function explore_jawai_admin_edit_posts_per_page( $per_page, $post_type ) {
	if ( 'post' === $post_type && current_user_can( 'edit_others_posts' ) ) {
		return max( (int) $per_page, 50 );
	}
	return $per_page;
}
add_filter( 'edit_posts_per_page', 'explore_jawai_admin_edit_posts_per_page', 10, 2 );