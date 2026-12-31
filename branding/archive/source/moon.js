const cx=960,cy=1130;let o='';const ring=(r,w=1,a=.6)=>o+=`<circle cx="${cx}" cy="${cy}" r="${r}" stroke-width="${w}" opacity="${a}"/>`;
const rot=(n,f,off=0)=>{for(let i=0;i<n;i++){const a=-92+184*(i+off)/(n-1);o+=`<g transform="translate(${cx} ${cy}) rotate(${a.toFixed(3)})">${f(i)}</g>`}};
const A=a=>`opacity="${a}"`;
// Flames
ring(905,2.2,.9);ring(896,.8,.5);rot(61,()=>`<path ${A(.85)} d="M-20-804C-26-838-6-846-8-886 12-868 22-842 12-826 24-832 25-846 22-856 34-836 30-812 20-804M-11-806C-14-826 0-834 2-856 10-836 2-828 4-806"/>`);
ring(798,1.6,.85);ring(782,1.6,.85);rot(151,()=>`<circle cy="-790" r="3.200" fill="url(#gg)" stroke="none" ${A(.75)}/>`);ring(774,.8,.5);
// Scrolling vine
{let p='';for(let i=0;i<=720;i++){const t=(-92+184*i/720)*Math.PI/180,r=700+30*Math.sin(i/720*Math.PI*30);p+=(i?'L':'M')+(cx+r*Math.sin(t)).toFixed(1)+' '+(cy-r*Math.cos(t)).toFixed(1);}o+=`<path d="${p}" stroke-width="2.400" opacity=".9"/>`;}
rot(31,i=>{const s=i%2?-1:1;return `<g transform="translate(0 -700) scale(1 ${s})"><path ${A(.85)} stroke-width="1.500" d="M-34 6C-30-26 4-36 16-14 25 4 8 20-5 13-15 7-12-7-1-6 6-5 6 3 1 4"/><path ${A(.7)} d="M16-14C30-24 38-40 34-54 20-50 10-38 10-24M-22-20C-34-26-42-38-40-52-26-48-16-38-14-27M-5 13C-6 26 2 36 14 40 18 28 12 18 4 13"/></g>`});
ring(630,1.6,.85);ring(616,1.6,.85);rot(121,()=>`<circle cy="-623" r="3" fill="url(#gg)" stroke="none" ${A(.75)}/>`);ring(608,.8,.5);
// Procession of lozenges
rot(47,i=>`<path ${A(.8)} d="M0-594L16-562 0-530-16-562ZM0-580L9-562 0-544-9-562Z"/><circle cx="19" cy="-534" r="1.800" ${A(.6)}/>`);
ring(518,1.600,.85);ring(508,.8,.5);
// Lotus
rot(19,()=>`<path ${A(.9)} stroke-width="1.700" d="M-46-330C-58-404-34-456 0-494 34-456 58-404 46-330"/><path ${A(.55)} d="M-33-330C-42-394-24-436 0-466 24-436 42-394 33-330M0-466V-330M-11-442C-19-404-19-364-15-330M11-442C19-404 19-364 15-330"/>`);
rot(18,()=>`<path ${A(.6)} d="M-18-452C-14-472-8-484 0-498 8-484 14-472 18-452"/>`);
ring(330,2,.9);ring(320,.8,.5);rot(25,()=>`<path ${A(.85)} d="M-18-222C-24-262-14-288 0-308 14-288 24-262 18-222M0-296V-222"/>`);ring(222,1.600,.85);ring(206,.8,.5);
