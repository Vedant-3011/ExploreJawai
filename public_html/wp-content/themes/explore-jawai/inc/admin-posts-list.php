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
		'wpseo-metadesc',
		'wpseo-title',
		'wpseo-focuskw',
		'wpseo-links',
		'wpseo-linked',
		'wpseo-links-to',
		'wpseo-links-out',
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

/**
 * Admin CSS for post list table layout.
 */
function explore_jawai_admin_posts_list_assets( $hook ) {
	if ( 'edit.php' !== $hook ) {
		return;
	}
	wp_enqueue_style(
		'explore-jawai-admin-posts-list',
		get_stylesheet_directory_uri() . '/assets/css/admin-posts-list.css',
		array(),
		'2.5.3'
	);
}
add_action( 'admin_enqueue_scripts', 'explore_jawai_admin_posts_list_assets' );