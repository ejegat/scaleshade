/// French plural for a count and a regular noun: "1 pot", "3 pots".
String plural(int count, String word) => '$count $word${count > 1 ? 's' : ''}';
